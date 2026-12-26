// nullos page in System Settings: the mode (null-mode) and the bar (null-bar).
// Every change applies at once by running those commands, so the page has no Apply button.
#include <KPluginFactory>
#include <KQuickConfigModule>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QStandardPaths>

class NullosKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(QString barPosition READ barPosition NOTIFY changed)
    Q_PROPERTY(QString barHiding READ barHiding NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)

public:
    NullosKcm(QObject *parent, const KPluginMetaData &data)
        : KQuickConfigModule(parent, data)
    {
        setButtons(NoAdditionalButton);
    }

    QString mode() const { return m_mode; }
    QString barPosition() const { return m_barPosition; }
    QString barHiding() const { return m_barHiding; }
    bool busy() const { return m_busy; }
    QString error() const { return m_error; }

    void load() override
    {
        readMode();
        readBar();
        Q_EMIT changed();
    }

    Q_INVOKABLE void setMode(const QString &m)
    {
        if (m == m_mode || m_busy) return;
        run(QStringLiteral("null-mode"), m, [this, m] { m_mode = m; });
    }
    Q_INVOKABLE void setBarPosition(const QString &p)
    {
        if (p == m_barPosition || m_busy) return;
        run(QStringLiteral("null-bar"), p, [this, p] { m_barPosition = p; });
    }
    Q_INVOKABLE void setBarHiding(const QString &h)
    {
        if (h == m_barHiding || m_busy) return;
        run(QStringLiteral("null-bar"), h, [this, h] { m_barHiding = h; });
    }

Q_SIGNALS:
    void changed();

private:
    void readMode()
    {
        QFile f(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/nullos-mode"));
        m_mode = f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()).trimmed() : QString();
    }

    void readBar()
    {
        // "null-bar status" prints e.g. "center dodge"
        QProcess p;
        p.start(QStringLiteral("null-bar"), {QStringLiteral("status")});
        if (p.waitForFinished(5000)) {
            const QStringList w = QString::fromUtf8(p.readAllStandardOutput()).split(QLatin1Char(' '), Qt::SkipEmptyParts);
            if (w.size() >= 2) {
                m_barPosition = w.at(0).trimmed();
                m_barHiding = w.at(1).trimmed();
            }
        }
    }

    template<typename F>
    void run(const QString &cmd, const QString &arg, F onOk)
    {
        m_busy = true;
        m_error.clear();
        Q_EMIT changed();
        auto *p = new QProcess(this);
        connect(p, &QProcess::finished, this, [this, p, onOk, cmd](int code, QProcess::ExitStatus st) {
            if (st == QProcess::NormalExit && code == 0) {
                onOk();
            } else {
                const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
                m_error = err.isEmpty() ? cmd + QStringLiteral(" failed") : err;
            }
            m_busy = false;
            Q_EMIT changed();
            p->deleteLater();
        });
        connect(p, &QProcess::errorOccurred, this, [this, p, cmd](QProcess::ProcessError e) {
            if (e != QProcess::FailedToStart) return;
            m_error = cmd + QStringLiteral(" is not installed");
            m_busy = false;
            Q_EMIT changed();
            p->deleteLater();
        });
        p->start(cmd, {arg});
    }

    QString m_mode, m_barPosition, m_barHiding, m_error;
    bool m_busy = false;
};

K_PLUGIN_CLASS_WITH_JSON(NullosKcm, "kcm_nullos.json")

#include "kcm_nullos.moc"
