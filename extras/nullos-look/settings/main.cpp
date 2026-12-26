// nullos Settings: a small Qt Quick app. The changes run null-mode and null-bar, which
// already do the work, so there is no Apply button: each click applies at once.
#include <QApplication>
#include <QFile>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString mode MEMBER m_mode NOTIFY changed)
    Q_PROPERTY(QString barEdge MEMBER m_edge NOTIFY changed)
    Q_PROPERTY(QString barStyle MEMBER m_style NOTIFY changed)
    Q_PROPERTY(QString barHiding MEMBER m_hiding NOTIFY changed)
    Q_PROPERTY(bool busy MEMBER m_busy NOTIFY changed)
    Q_PROPERTY(QString error MEMBER m_error NOTIFY changed)

public:
    Backend() { reload(); }

    Q_INVOKABLE void reload()
    {
        const QString cfg = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
        m_mode = readFile(cfg + QStringLiteral("/nullos-mode"));
        // null-bar keeps "wall style hiding", e.g. "bottom float dodge"
        const QStringList bar = readFile(cfg + QStringLiteral("/nullos-bar")).split(QLatin1Char(' '), Qt::SkipEmptyParts);
        m_edge = bar.value(0, QStringLiteral("bottom"));
        m_style = bar.value(1, QStringLiteral("float"));
        m_hiding = bar.value(2, QStringLiteral("dodge"));
        Q_EMIT changed();
    }

    Q_INVOKABLE void setMode(const QString &m)
    {
        if (m != m_mode) run(QStringLiteral("null-mode"), {m});
    }
    Q_INVOKABLE void placeBar(const QString &edge, const QString &style)
    {
        if (edge != m_edge || style != m_style) run(QStringLiteral("null-bar"), {QStringLiteral("place"), edge, style});
    }
    Q_INVOKABLE void setBarHiding(const QString &h)
    {
        if (h != m_hiding) run(QStringLiteral("null-bar"), {h});
    }
    Q_INVOKABLE void openSystemSettings()
    {
        QProcess::startDetached(QStringLiteral("systemsettings"), {});
    }

Q_SIGNALS:
    void changed();

private:
    static QString readFile(const QString &path)
    {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()).trimmed() : QString();
    }

    void run(const QString &cmd, const QStringList &args)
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
    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("nullos"), &backend);
    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) return 1;
    return app.exec();
}

#include "main.moc"
