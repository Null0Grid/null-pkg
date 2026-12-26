// nullos Settings: a small Qt Quick app. The pages (qml/) do their work through the system's
// own tools: null-mode and null-bar for the look, nmcli and NetworkManager for the network,
// kscreen-doctor for the display, pactl for sound, null for apps, pkexec where root is needed.
// A change applies at once, so there is no Apply button.
#include <QApplication>
#include <QCommandLineParser>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMetaType>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusReply>
#include <QDir>
#include <QFile>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QUrl>

using NMSettings = QMap<QString, QVariantMap>;   // NetworkManager's a{sa{sv}}
Q_DECLARE_METATYPE(NMSettings)

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString mode MEMBER m_mode NOTIFY changed)
    Q_PROPERTY(QString barEdge MEMBER m_edge NOTIFY changed)
    Q_PROPERTY(QString barStyle MEMBER m_style NOTIFY changed)
    Q_PROPERTY(QString barHiding MEMBER m_hiding NOTIFY changed)
    Q_PROPERTY(bool busy MEMBER m_busy NOTIFY changed)
    Q_PROPERTY(QString error MEMBER m_error NOTIFY changed)
    Q_PROPERTY(QString userName READ userName CONSTANT)
    Q_PROPERTY(QString home READ home CONSTANT)

public:
    Backend() { reload(); }

    QString userName() const { return qEnvironmentVariable("USER"); }
    QString home() const { return QDir::homePath(); }

    Q_INVOKABLE void reload()
    {
        const QString cfg = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
        m_mode = readFile(cfg + QStringLiteral("/nullos-mode")).trimmed();
        // null-bar keeps "wall style hiding", e.g. "bottom float dodge"
        const QStringList bar = readFile(cfg + QStringLiteral("/nullos-bar")).trimmed().split(QLatin1Char(' '), Qt::SkipEmptyParts);
        m_edge = bar.value(0, QStringLiteral("bottom"));
        m_style = bar.value(1, QStringLiteral("float"));
        m_hiding = bar.value(2, QStringLiteral("dodge"));
        Q_EMIT changed();
    }

    // ---- the look (one change at a time; the page shows busy meanwhile)
    Q_INVOKABLE void setMode(const QString &m) { if (m != m_mode) look(QStringLiteral("null-mode"), {m}); }
    Q_INVOKABLE void placeBar(const QString &edge, const QString &style)
    {
        if (edge != m_edge || style != m_style) look(QStringLiteral("null-bar"), {QStringLiteral("place"), edge, style});
    }
    Q_INVOKABLE void setBarHiding(const QString &h) { if (h != m_hiding) look(QStringLiteral("null-bar"), {h}); }
    Q_INVOKABLE void clearError() { m_error.clear(); Q_EMIT changed(); }

    // ---- tools for the pages
    // read: run a quick command and return what it printed ("" if it failed or took over 8 s)
    Q_INVOKABLE QString read(const QString &cmd, const QStringList &args)
    {
        QProcess p;
        p.start(cmd, args);
        if (!p.waitForFinished(8000) || p.exitStatus() != QProcess::NormalExit) { p.kill(); return QString(); }
        return QString::fromUtf8(p.readAllStandardOutput());
    }
    // start: run a command in the background; done(tag, exitCode, output) when it ends.
    // input goes to its stdin (a password for chpasswd, say), never on its command line.
    Q_INVOKABLE void start(const QString &tag, const QString &cmd, const QStringList &args, const QString &input = QString())
    {
        auto *p = new QProcess(this);
        p->setProcessChannelMode(QProcess::MergedChannels);
        connect(p, &QProcess::finished, this, [this, p, tag](int code, QProcess::ExitStatus st) {
            Q_EMIT done(tag, st == QProcess::NormalExit ? code : -1, QString::fromUtf8(p->readAll()).trimmed());
            p->deleteLater();
        });
        connect(p, &QProcess::errorOccurred, this, [this, p, tag, cmd](QProcess::ProcessError e) {
            if (e != QProcess::FailedToStart) return;
            Q_EMIT done(tag, -1, cmd + QStringLiteral(" is not installed"));
            p->deleteLater();
        });
        p->start(cmd, args);
        if (!input.isEmpty()) { p->write(input.toUtf8()); }
        p->closeWriteChannel();
    }
    Q_INVOKABLE QString readFile(const QString &path) const
    {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()) : QString();
    }
    Q_INVOKABLE bool exists(const QString &path) const { return QFile::exists(path); }
    // the account picture: Plasma's menu and lock screen read ~/.face.icon
    Q_INVOKABLE bool setPicture(const QUrl &image)
    {
        const QString dst = QDir::homePath() + QStringLiteral("/.face.icon");
        QFile::remove(dst);
        const bool ok = QFile::copy(image.toLocalFile(), dst);
        Q_EMIT pictureChanged();
        return ok;
    }

    // Join a Wi-Fi network with a password, through NetworkManager's D-Bus API, so the
    // password is never on a command line. Ends with done("wifi", 0 or 1, message).
    Q_INVOKABLE void joinWifi(const QString &iface, const QString &ssid, const QString &password)
    {
        QDBusInterface nm(QStringLiteral("org.freedesktop.NetworkManager"), QStringLiteral("/org/freedesktop/NetworkManager"),
                          QStringLiteral("org.freedesktop.NetworkManager"), QDBusConnection::systemBus());
        QDBusReply<QDBusObjectPath> dev = nm.call(QStringLiteral("GetDeviceByIpIface"), iface);
        if (!dev.isValid()) { Q_EMIT done(QStringLiteral("wifi"), 1, dev.error().message()); return; }
        NMSettings s;
        s[QStringLiteral("connection")] = {{QStringLiteral("id"), ssid}, {QStringLiteral("type"), QStringLiteral("802-11-wireless")}};
        s[QStringLiteral("802-11-wireless")] = {{QStringLiteral("ssid"), ssid.toUtf8()}, {QStringLiteral("mode"), QStringLiteral("infrastructure")}};
        s[QStringLiteral("802-11-wireless-security")] = {{QStringLiteral("key-mgmt"), QStringLiteral("wpa-psk")}, {QStringLiteral("psk"), password}};
        QDBusPendingCall call = nm.asyncCall(QStringLiteral("AddAndActivateConnection"), QVariant::fromValue(s),
                                             QVariant::fromValue(dev.value()), QVariant::fromValue(QDBusObjectPath(QStringLiteral("/"))));
        auto *w = new QDBusPendingCallWatcher(call, this);
        connect(w, &QDBusPendingCallWatcher::finished, this, [this, w] {
            QDBusPendingReply<QDBusObjectPath, QDBusObjectPath> r = *w;
            Q_EMIT done(QStringLiteral("wifi"), r.isError() ? 1 : 0, r.isError() ? r.error().message() : QString());
            w->deleteLater();
        });
    }

Q_SIGNALS:
    void changed();
    void done(const QString &tag, int code, const QString &output);
    void pictureChanged();

private:
    void look(const QString &cmd, const QStringList &args)
    {
        if (m_busy) return;
        m_busy = true;
        m_error.clear();
        Q_EMIT changed();
        auto *p = new QProcess(this);
        p->setProcessChannelMode(QProcess::MergedChannels);
        connect(p, &QProcess::finished, this, [this, p, cmd](int code, QProcess::ExitStatus st) {
            if (st != QProcess::NormalExit || code != 0) {
                const QString out = QString::fromUtf8(p->readAll()).trimmed();
                m_error = out.isEmpty() ? cmd + QStringLiteral(" failed") : out.section(QLatin1Char('\n'), -1);
            }
            m_busy = false;
            p->deleteLater();
            reload();
        });
        connect(p, &QProcess::errorOccurred, this, [this, p, cmd](QProcess::ProcessError e) {
            if (e != QProcess::FailedToStart) return;
            m_error = cmd + QStringLiteral(" is not installed");
            m_busy = false;
            p->deleteLater();
            Q_EMIT changed();
        });
        p->start(cmd, args);
    }

    QString m_mode, m_edge, m_style, m_hiding, m_error;
    bool m_busy = false;
};

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);   // a widgets app, so Qt Quick Controls use the KDE style
    app.setApplicationName(QStringLiteral("null-settings"));
    app.setApplicationDisplayName(QStringLiteral("Settings"));
    app.setDesktopFileName(QStringLiteral("nullos-settings"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("preferences-system")));
    qDBusRegisterMetaType<NMSettings>();

    QCommandLineParser cli;
    cli.addHelpOption();
    cli.addOption({QStringLiteral("page"), QStringLiteral("Open this page: network, display, sound, appearance, taskbar, apps, users, about"),
                   QStringLiteral("name")});
    cli.process(app);

    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("nullos"), &backend);
    engine.rootContext()->setContextProperty(QStringLiteral("startPage"), cli.value(QStringLiteral("page")));
    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) return 1;
    return app.exec();
}

#include "main.moc"
