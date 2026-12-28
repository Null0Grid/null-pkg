// Null Store: apps from null and Flathub. The pages (qml/) read everything through
// null-store-backend (JSON) and install, update and remove with flatpak --user and null,
// which need no password for your own apps.
#include <QApplication>
#include <QCommandLineParser>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QIcon>
#include <QProcess>
#include <QProcessEnvironment>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QUrl>

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString home READ home CONSTANT)
    Q_PROPERTY(QString helper READ helper CONSTANT)
    Q_PROPERTY(QString flatpakDir READ flatpakDir CONSTANT)

public:
    using QObject::QObject;
    QString home() const { return QDir::homePath(); }
    // the backend next to the program (a build folder) or the installed one
    QString helper() const
    {
        const QString local = QCoreApplication::applicationDirPath() + QStringLiteral("/null-store-backend");
        if (QFileInfo(local).isExecutable()) return local;
        return QStringLiteral("/usr/libexec/null-store-backend");
    }
    QString flatpakDir() const
    {
        const QString d = qEnvironmentVariable("FLATPAK_USER_DIR");
        return d.isEmpty() ? home() + QStringLiteral("/Applications/.store/flatpak") : d;
    }

    // start: run a command in the background; done(tag, exitCode, output) when it ends
    Q_INVOKABLE void start(const QString &tag, const QString &cmd, const QStringList &args)
    {
        auto *p = new QProcess(this);
        p->setProcessChannelMode(QProcess::MergedChannels);
        QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
        env.insert(QStringLiteral("FLATPAK_USER_DIR"), flatpakDir());
        p->setProcessEnvironment(env);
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
        p->closeWriteChannel();
    }
    // open an installed app through its menu entry (terminal apps open in a terminal)
    Q_INVOKABLE bool launch(const QString &source, const QString &id)
    {
        QStringList entries;
        if (source == QStringLiteral("flathub")) {
            entries << flatpakDir() + QStringLiteral("/exports/share/applications/") + id + QStringLiteral(".desktop");
        } else if (source == QStringLiteral("community")) {
            entries << home() + QStringLiteral("/.local/share/applications/null-ai-") + id + QStringLiteral(".desktop");
        } else {
            entries << home() + QStringLiteral("/.local/share/applications/null-") + id + QStringLiteral(".desktop")
                    << QStringLiteral("/usr/share/applications/null-") + id + QStringLiteral(".desktop");
        }
        for (const QString &e : entries)
            if (QFile::exists(e) && QProcess::startDetached(QStringLiteral("kioclient"), {QStringLiteral("exec"), e}))
                return true;
        if (source == QStringLiteral("flathub"))
            return QProcess::startDetached(QStringLiteral("flatpak"), {QStringLiteral("run"), id});
        if (source == QStringLiteral("community")) return false;
        return QProcess::startDetached(id, {});
    }
    Q_INVOKABLE bool exists(const QString &path) const { return QFile::exists(path); }

Q_SIGNALS:
    void done(const QString &tag, int code, const QString &output);
};

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("null-store"));
    app.setApplicationDisplayName(QStringLiteral("Null Store"));
    app.setDesktopFileName(QStringLiteral("nullos-store"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("nullos-store"), QIcon(QStringLiteral(":/icons/nullos-store.svg"))));
    QCommandLineParser cli;
    cli.addHelpOption();
    cli.addOption({QStringLiteral("page"), QStringLiteral("Open this page: home, search, installed, updates"), QStringLiteral("page")});
    cli.addOption({QStringLiteral("app"), QStringLiteral("Open this app's page: flathub:<id> or null:<recipe>"), QStringLiteral("key")});
    cli.addPositionalArgument(QStringLiteral("file"), QStringLiteral("A .flatpakref or .flatpak file to install"));
    cli.process(app);

    Backend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("store"), &backend);
    engine.rootContext()->setContextProperty(QStringLiteral("startPage"), cli.value(QStringLiteral("page")));
    engine.rootContext()->setContextProperty(QStringLiteral("startApp"), cli.value(QStringLiteral("app")));
    const QStringList files = cli.positionalArguments();
    engine.rootContext()->setContextProperty(QStringLiteral("startFile"),
        files.isEmpty() ? QString() : QUrl::fromUserInput(files.first(), QDir::currentPath()).toLocalFile());
    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) return 1;
    return app.exec();
}

#include "main.moc"
