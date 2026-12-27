// nullos Settings: a small Qt Quick app. The pages (qml/) do their work through the system's
// own tools: null-mode and null-bar for the look, nmcli and NetworkManager for the network,
// kscreen-doctor for the display, pactl for sound, null for apps, pkexec where root is needed.
// A change applies at once, so there is no Apply button.
#include <QApplication>
#include <QCommandLineParser>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusVariant>
#include <QHash>
#include <QDBusMetaType>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusReply>
#include <QDir>
#include <QFileInfo>
#include <QSettings>
#include <algorithm>
#include <QDirIterator>
#include <QSet>
#include <QFile>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QUrl>

using NMSettings = QMap<QString, QVariantMap>;   // NetworkManager's a{sa{sv}}; also one object's interfaces
using ManagedObjects = QMap<QDBusObjectPath, NMSettings>;   // org.freedesktop.DBus.ObjectManager's a{oa{sa{sv}}}
Q_DECLARE_METATYPE(NMSettings)
Q_DECLARE_METATYPE(ManagedObjects)
using AppPermissions = QMap<QString, QStringList>;          // the permission store's a{sas}: app -> values
Q_DECLARE_METATYPE(AppPermissions)

// Bluetooth SIG company IDs that devices announce in their adverts (the common ones)
static QString companyName(quint16 id)
{
    static const QHash<quint16, QString> names = {
        {0x0006, QStringLiteral("Microsoft")}, {0x004C, QStringLiteral("Apple")}, {0x0075, QStringLiteral("Samsung")},
        {0x00E0, QStringLiteral("Google")}, {0x012D, QStringLiteral("Sony")}, {0x009E, QStringLiteral("Bose")},
        {0x0057, QStringLiteral("Harman")}, {0x0087, QStringLiteral("Garmin")}, {0x0157, QStringLiteral("Huami")},
        {0x038F, QStringLiteral("Xiaomi")}, {0x0059, QStringLiteral("Nordic Semiconductor")}, {0x000F, QStringLiteral("Broadcom")},
        {0x000A, QStringLiteral("Qualcomm")}, {0x0002, QStringLiteral("Intel")}, {0x01DA, QStringLiteral("Logitech")},
        {0x00D2, QStringLiteral("Dialog Semiconductor")}, {0x0310, QStringLiteral("SGL Italia")}, {0x02E5, QStringLiteral("Espressif")},
        {0x0171, QStringLiteral("Amazon")}, {0x0499, QStringLiteral("Ruuvi")}, {0x0822, QStringLiteral("Tile")},
        {0x00C4, QStringLiteral("LG")}, {0x0046, QStringLiteral("MediaTek")}, {0x0131, QStringLiteral("Cypress")},
        {0x1915, QStringLiteral("Nothing")}, {0x027D, QStringLiteral("Huawei")}, {0x0397, QStringLiteral("Meta")},
        {0x05A7, QStringLiteral("Sonos")}, {0x0078, QStringLiteral("Nike")}, {0x00D7, QStringLiteral("Qualcomm")}};
    return names.value(id);
}

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString mode MEMBER m_mode NOTIFY changed)
    Q_PROPERTY(QString barEdge MEMBER m_edge NOTIFY changed)
    Q_PROPERTY(QString barStyle MEMBER m_style NOTIFY changed)
    Q_PROPERTY(QString barHiding MEMBER m_hiding NOTIFY changed)
    Q_PROPERTY(QString barStart MEMBER m_start NOTIFY changed)
    Q_PROPERTY(bool busy MEMBER m_busy NOTIFY changed)
    Q_PROPERTY(QString error MEMBER m_error NOTIFY changed)
    Q_PROPERTY(QString userName READ userName CONSTANT)
    Q_PROPERTY(QString home READ home CONSTANT)

public:
    Backend() { reload(); }

    // A D-Bus call that never starts a stopped service and gives up after 3 s, so a page
    // can't freeze the window: QDBusInterface would introspect first and could wait 25 s.
    static QDBusMessage msg(const QString &service, const QString &path, const QString &iface, const QString &method, const QVariantList &args = {})
    {
        QDBusMessage m = QDBusMessage::createMethodCall(service, path, iface, method);
        m.setArguments(args);
        m.setAutoStartService(false);
        return m;
    }
    static bool running(const QDBusConnection &bus, const QString &service)
    {
        return bus.interface() && bus.interface()->isServiceRegistered(service).value();
    }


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
        m_start = bar.value(3, QStringLiteral("kickoff"));
        Q_EMIT changed();
    }

    // ---- the look (one change at a time; the page shows busy meanwhile)
    Q_INVOKABLE void setMode(const QString &m) { if (m != m_mode) look(QStringLiteral("null-mode"), {m}); }
    Q_INVOKABLE void placeBar(const QString &edge, const QString &style)
    {
        if (edge != m_edge || style != m_style) look(QStringLiteral("null-bar"), {QStringLiteral("place"), edge, style});
    }
    Q_INVOKABLE void setBarHiding(const QString &h) { if (h != m_hiding) look(QStringLiteral("null-bar"), {h}); }
    Q_INVOKABLE void setBarStart(const QString &s) { if (s != m_start) look(QStringLiteral("null-bar"), {QStringLiteral("start"), s}); }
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
    // ---- mice, touchpads and keyboards, live through KWin (Wayland). KWin saves each change
    // to ~/.config/kcminputrc itself, per device, so it sticks after a restart.
    Q_INVOKABLE QVariantList inputDevices()
    {
        QVariantList out;
        QDBusConnection bus = QDBusConnection::sessionBus();
        const QString kwin = QStringLiteral("org.kde.KWin");
        if (!running(bus, kwin)) return out;
        QDBusMessage r = bus.call(msg(kwin, QStringLiteral("/org/kde/KWin/InputDevice"), QStringLiteral("org.freedesktop.DBus.Properties"),
                                      QStringLiteral("Get"), {QStringLiteral("org.kde.KWin.InputDeviceManager"), QStringLiteral("devicesSysNames")}), QDBus::Block, 3000);
        if (r.type() != QDBusMessage::ReplyMessage || r.arguments().isEmpty()) return out;
        const QStringList names = qvariant_cast<QDBusVariant>(r.arguments().at(0)).variant().toStringList();
        for (const QString &n : names) {
            QDBusMessage d = bus.call(msg(kwin, QStringLiteral("/org/kde/KWin/InputDevice/") + n, QStringLiteral("org.freedesktop.DBus.Properties"),
                                          QStringLiteral("GetAll"), {QStringLiteral("org.kde.KWin.InputDevice")}), QDBus::Block, 3000);
            if (d.type() != QDBusMessage::ReplyMessage || d.arguments().isEmpty()) continue;
            QVariantMap m;
            const QDBusArgument arg = d.arguments().at(0).value<QDBusArgument>();
            arg >> m;
            m.insert(QStringLiteral("sysName"), n);
            out << m;
        }
        return out;
    }
    Q_INVOKABLE bool inputSet(const QString &sysName, const QString &prop, const QVariant &value)
    {
        static const QSet<QString> reals = {QStringLiteral("pointerAcceleration"), QStringLiteral("scrollFactor")};
        const QVariant v = reals.contains(prop) ? QVariant(value.toDouble()) : value;
        QDBusMessage r = QDBusConnection::sessionBus().call(
            msg(QStringLiteral("org.kde.KWin"), QStringLiteral("/org/kde/KWin/InputDevice/") + sysName, QStringLiteral("org.freedesktop.DBus.Properties"),
                QStringLiteral("Set"), {QStringLiteral("org.kde.KWin.InputDevice"), prop, QVariant::fromValue(QDBusVariant(v))}), QDBus::Block, 3000);
        return r.type() == QDBusMessage::ReplyMessage;
    }
    // a test notification through the desktop's notification service
    Q_INVOKABLE bool notify(const QString &summary, const QString &body)
    {
        QDBusMessage r = QDBusConnection::sessionBus().call(
            msg(QStringLiteral("org.freedesktop.Notifications"), QStringLiteral("/org/freedesktop/Notifications"), QStringLiteral("org.freedesktop.Notifications"),
                QStringLiteral("Notify"), {QStringLiteral("Settings"), 0u, QStringLiteral("preferences-desktop-notification"), summary, body,
                                           QStringList(), QVariantMap(), -1}), QDBus::Block, 3000);
        return r.type() == QDBusMessage::ReplyMessage;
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
        const QString svc = QStringLiteral("org.freedesktop.NetworkManager"), path = QStringLiteral("/org/freedesktop/NetworkManager");
        QDBusReply<QDBusObjectPath> dev = QDBusConnection::systemBus().call(msg(svc, path, svc, QStringLiteral("GetDeviceByIpIface"), {iface}), QDBus::Block, 3000);
        if (!dev.isValid()) { Q_EMIT done(QStringLiteral("wifi"), 1, dev.error().message()); return; }
        NMSettings s;
        s[QStringLiteral("connection")] = {{QStringLiteral("id"), ssid}, {QStringLiteral("type"), QStringLiteral("802-11-wireless")}};
        s[QStringLiteral("802-11-wireless")] = {{QStringLiteral("ssid"), ssid.toUtf8()}, {QStringLiteral("mode"), QStringLiteral("infrastructure")}};
        s[QStringLiteral("802-11-wireless-security")] = {{QStringLiteral("key-mgmt"), QStringLiteral("wpa-psk")}, {QStringLiteral("psk"), password}};
        QDBusPendingCall call = QDBusConnection::systemBus().asyncCall(msg(svc, path, svc, QStringLiteral("AddAndActivateConnection"),
            {QVariant::fromValue(s), QVariant::fromValue(dev.value()), QVariant::fromValue(QDBusObjectPath(QStringLiteral("/")))}), 30000);
        auto *w = new QDBusPendingCallWatcher(call, this);
        connect(w, &QDBusPendingCallWatcher::finished, this, [this, w] {
            QDBusPendingReply<QDBusObjectPath, QDBusObjectPath> r = *w;
            Q_EMIT done(QStringLiteral("wifi"), r.isError() ? 1 : 0, r.isError() ? r.error().message() : QString());
            w->deleteLater();
        });
    }

    // ---- Default Apps page: every app the menus show, with the file types it opens
    Q_INVOKABLE QVariantList apps()
    {
        QVariantList out;
        QSet<QString> seen;
        QStringList dirs = QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);   // user first
        dirs << QStringLiteral("/var/lib/flatpak/exports/share/applications")
             << QDir::homePath() + QStringLiteral("/.local/share/flatpak/exports/share/applications");
        for (const QString &dir : std::as_const(dirs)) {
            QDirIterator it(dir, {QStringLiteral("*.desktop")}, QDir::Files, QDirIterator::Subdirectories);
            while (it.hasNext()) {
                const QString path = it.next();
                const QString id = QDir(dir).relativeFilePath(path).replace(QLatin1Char('/'), QLatin1Char('-'));
                if (seen.contains(id)) continue;   // the first one found wins, as in the menus
                seen.insert(id);
                QFile f(path);
                if (!f.open(QIODevice::ReadOnly)) continue;
                QVariantMap app{{QStringLiteral("id"), id}, {QStringLiteral("path"), path}};
                bool inEntry = false, hidden = false;
                while (!f.atEnd()) {
                    const QString l = QString::fromUtf8(f.readLine()).trimmed();
                    if (l.startsWith(QLatin1Char('['))) { inEntry = (l == QStringLiteral("[Desktop Entry]")); continue; }
                    if (!inEntry) continue;
                    const int eq = l.indexOf(QLatin1Char('='));
                    if (eq < 0) continue;
                    const QString k = l.left(eq).trimmed(), v = l.mid(eq + 1).trimmed();
                    if (k == QStringLiteral("Name") || k == QStringLiteral("Icon") || k == QStringLiteral("Exec"))
                        app[k.toLower()] = v;
                    else if (k == QStringLiteral("MimeType")) app[QStringLiteral("mimes")] = v.split(QLatin1Char(';'), Qt::SkipEmptyParts);
                    else if (k == QStringLiteral("Categories")) app[QStringLiteral("categories")] = v.split(QLatin1Char(';'), Qt::SkipEmptyParts);
                    else if ((k == QStringLiteral("NoDisplay") || k == QStringLiteral("Hidden")) && v == QStringLiteral("true")) hidden = true;
                    else if (k == QStringLiteral("Type") && v != QStringLiteral("Application")) hidden = true;
                }
                if (!hidden && app.contains(QStringLiteral("name"))) out << app;
            }
        }
        return out;
    }

    // ---- Autostart page: ~/.config/autostart, over the system's /etc/xdg/autostart.
    // Turning a system entry off writes a copy with Hidden=true in ~/.config/autostart.
    Q_INVOKABLE QVariantList autostart()
    {
        QMap<QString, QVariantMap> byId;
        const QString user = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart");
        for (const QString &dir : {QStringLiteral("/etc/xdg/autostart"), user}) {
            const bool isUser = (dir == user);
            for (const QFileInfo &fi : QDir(dir).entryInfoList({QStringLiteral("*.desktop")}, QDir::Files)) {
                QVariantMap e = byId.value(fi.fileName());
                e[QStringLiteral("id")] = fi.fileName();
                if (!isUser) e[QStringLiteral("system")] = true;
                e[QStringLiteral("user")] = isUser || e.value(QStringLiteral("user")).toBool();
                bool hidden = false, inEntry = false;
                QFile f(fi.absoluteFilePath());
                if (!f.open(QIODevice::ReadOnly)) continue;
                while (!f.atEnd()) {
                    const QString l = QString::fromUtf8(f.readLine()).trimmed();
                    if (l.startsWith(QLatin1Char('['))) { inEntry = (l == QStringLiteral("[Desktop Entry]")); continue; }
                    if (!inEntry) continue;
                    const QString k = l.section(QLatin1Char('='), 0, 0).trimmed(), v = l.section(QLatin1Char('='), 1).trimmed();
                    if (k == QStringLiteral("Name") || k == QStringLiteral("Icon") || k == QStringLiteral("Exec") || k == QStringLiteral("Comment"))
                        e[k.toLower()] = v;
                    else if (k == QStringLiteral("Hidden") && v == QStringLiteral("true")) hidden = true;
                    else if (k == QStringLiteral("NoDisplay") && v == QStringLiteral("true") && !isUser) e[QStringLiteral("internal")] = true;
                    else if (k == QStringLiteral("OnlyShowIn") && !v.contains(QStringLiteral("KDE"))) e[QStringLiteral("internal")] = true;
                    else if (k == QStringLiteral("NotShowIn") && v.contains(QStringLiteral("KDE"))) e[QStringLiteral("internal")] = true;
                }
                e[QStringLiteral("enabled")] = !hidden;
                byId[fi.fileName()] = e;
            }
        }
        QVariantList out;
        for (const QVariantMap &e : std::as_const(byId)) out << e;
        return out;
    }
    Q_INVOKABLE bool autostartSet(const QString &id, bool enabled)
    {
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart");
        QDir().mkpath(dir);
        const QString dst = dir + QLatin1Char('/') + id;
        QString src = QFile::exists(dst) ? dst : QStringLiteral("/etc/xdg/autostart/") + id;
        QFile in(src);
        if (!in.open(QIODevice::ReadOnly)) return false;
        QStringList lines = QString::fromUtf8(in.readAll()).split(QLatin1Char('\n'));
        in.close();
        lines.erase(std::remove_if(lines.begin(), lines.end(), [](const QString &l) { return l.startsWith(QStringLiteral("Hidden=")); }), lines.end());
        const int at = lines.indexOf(QStringLiteral("[Desktop Entry]"));
        lines.insert(at < 0 ? 0 : at + 1, enabled ? QStringLiteral("Hidden=false") : QStringLiteral("Hidden=true"));
        QFile out(dst);
        if (!out.open(QIODevice::WriteOnly | QIODevice::Truncate)) return false;
        out.write(lines.join(QLatin1Char('\n')).toUtf8());
        return true;
    }
    Q_INVOKABLE bool autostartAdd(const QString &desktopPath)
    {
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart");
        QDir().mkpath(dir);
        const QString dst = dir + QLatin1Char('/') + QFileInfo(desktopPath).fileName();
        QFile::remove(dst);
        return QFile::copy(desktopPath, dst);
    }
    Q_INVOKABLE bool autostartRemove(const QString &id)
    {
        return QFile::remove(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/autostart/") + id);
    }

    // ---- Spell Check page: Sonnet keeps its settings with QSettings ("KDE", "Sonnet")
    Q_INVOKABLE QVariant sonnetGet(const QString &key, const QVariant &fallback) const
    {
        return QSettings(QStringLiteral("KDE"), QStringLiteral("Sonnet")).value(key, fallback);
    }
    Q_INVOKABLE void sonnetSet(const QString &key, const QVariant &value)
    {
        QSettings s(QStringLiteral("KDE"), QStringLiteral("Sonnet"));
        s.setValue(key, value);
    }

    // ---- Permissions page: the desktop's permission store (xdg-desktop-portal), where
    // Plasma keeps what each app was allowed: camera, location, notifications and so on
    Q_INVOKABLE QVariantList permissions(const QStringList &tables)
    {
        QVariantList out;
        const QDBusConnection bus = QDBusConnection::sessionBus();
        const QString svc = QStringLiteral("org.freedesktop.impl.portal.PermissionStore"), path = QStringLiteral("/org/freedesktop/impl/portal/PermissionStore");
        // the store is started on demand by the portals; starting it here is fine, but only once and briefly
        for (const QString &table : tables) {
            QDBusMessage listMsg = msg(svc, path, svc, QStringLiteral("List"), {table});
            listMsg.setAutoStartService(true);
            QDBusReply<QStringList> ids = bus.call(listMsg, QDBus::Block, 3000);
            if (!ids.isValid()) {
                if (ids.error().type() == QDBusError::NoReply || ids.error().type() == QDBusError::ServiceUnknown) break;   // no store: stop asking
                continue;
            }
            for (const QString &id : ids.value()) {
                const QDBusMessage r = bus.call(msg(svc, path, svc, QStringLiteral("Lookup"), {table, id}), QDBus::Block, 3000);
                if (r.type() != QDBusMessage::ReplyMessage || r.arguments().isEmpty()) continue;
                AppPermissions perms;
                r.arguments().at(0).value<QDBusArgument>() >> perms;
                for (auto it = perms.cbegin(); it != perms.cend(); ++it)
                    out << QVariantMap{{QStringLiteral("table"), table}, {QStringLiteral("id"), id},
                                       {QStringLiteral("app"), it.key()}, {QStringLiteral("value"), it.value()}};
            }
        }
        return out;
    }
    // allow or deny: values like ["yes"] / ["no"]; ends with done("perm", 0 or 1, message)
    Q_INVOKABLE void setPermission(const QString &table, const QString &id, const QString &app, const QStringList &value)
    {
        const QString svc = QStringLiteral("org.freedesktop.impl.portal.PermissionStore");
        permCall(QDBusConnection::sessionBus().asyncCall(msg(svc, QStringLiteral("/org/freedesktop/impl/portal/PermissionStore"), svc,
                                                              QStringLiteral("SetPermission"), {table, true, id, app, value}), 5000));
    }
    // forget: the app asks again next time
    Q_INVOKABLE void resetPermission(const QString &table, const QString &id, const QString &app)
    {
        const QString svc = QStringLiteral("org.freedesktop.impl.portal.PermissionStore");
        permCall(QDBusConnection::sessionBus().asyncCall(msg(svc, QStringLiteral("/org/freedesktop/impl/portal/PermissionStore"), svc,
                                                              QStringLiteral("DeletePermission"), {table, id, app}), 5000));
    }

    // ---- Signals page: the maker behind a MAC address, from hwdata's IEEE list
    Q_INVOKABLE QString vendor(const QString &mac)
    {
        if (m_oui.isEmpty()) {
            QFile f(QStringLiteral("/usr/share/hwdata/oui.txt"));
            if (f.open(QIODevice::ReadOnly)) {
                while (!f.atEnd()) {   // lines like "00-1A-2B   (hex)\t\tSome Company Inc."
                    const QString l = QString::fromUtf8(f.readLine());
                    if (l.size() > 18 && l.at(2) == QLatin1Char('-') && l.contains(QStringLiteral("(hex)")))
                        m_oui.insert(l.left(8).remove(QLatin1Char('-')).toUpper(), l.section(QStringLiteral("(hex)"), 1).trimmed());
                }
            }
            if (m_oui.isEmpty()) m_oui.insert(QStringLiteral("-"), QString());   // don't try again
        }
        const QString key = QString(mac).remove(QLatin1Char(':')).remove(QLatin1Char('-')).left(6).toUpper();
        return m_oui.value(key);
    }

    // ---- Bluetooth, through BlueZ on the system bus
    Q_INVOKABLE QVariantMap btAdapter()
    {
        QVariantMap out{{QStringLiteral("present"), false}};
        const ManagedObjects objs = btObjects();
        for (auto it = objs.cbegin(); it != objs.cend(); ++it) {
            const QVariantMap a = it.value().value(QStringLiteral("org.bluez.Adapter1"));
            if (a.isEmpty()) continue;
            m_adapter = it.key().path();
            out = {{QStringLiteral("present"), true}, {QStringLiteral("path"), m_adapter},
                   {QStringLiteral("name"), a.value(QStringLiteral("Alias"))}, {QStringLiteral("address"), a.value(QStringLiteral("Address"))},
                   {QStringLiteral("powered"), a.value(QStringLiteral("Powered"))}, {QStringLiteral("discovering"), a.value(QStringLiteral("Discovering"))}};
            break;
        }
        out[QStringLiteral("service")] = running(QDBusConnection::systemBus(), QStringLiteral("org.bluez"));
        return out;
    }
    Q_INVOKABLE QVariantList btDevices()
    {
        QVariantList out;
        const ManagedObjects objs = btObjects();
        for (auto it = objs.cbegin(); it != objs.cend(); ++it) {
            const QVariantMap d = it.value().value(QStringLiteral("org.bluez.Device1"));
            if (d.isEmpty()) continue;
            const QString addr = d.value(QStringLiteral("Address")).toString();
            const QString addrType = d.value(QStringLiteral("AddressType")).toString();   // public or random
            QString maker;
            if (d.contains(QStringLiteral("ManufacturerData"))) {
                const QDBusArgument arg = d.value(QStringLiteral("ManufacturerData")).value<QDBusArgument>();
                arg.beginMap();
                while (!arg.atEnd() && maker.isEmpty()) {
                    quint16 id; QDBusVariant v;
                    arg.beginMapEntry(); arg >> id >> v; arg.endMapEntry();
                    maker = companyName(id);
                    if (maker.isEmpty()) maker = QStringLiteral("company 0x%1").arg(id, 4, 16, QLatin1Char('0'));
                }
                arg.endMap();
            }
            if (maker.isEmpty() && addrType == QStringLiteral("public")) maker = vendor(addr);
            QVariantMap m{{QStringLiteral("path"), it.key().path()}, {QStringLiteral("address"), addr},
                          {QStringLiteral("addressType"), addrType},
                          {QStringLiteral("name"), d.value(QStringLiteral("Name"), QString())},
                          {QStringLiteral("alias"), d.value(QStringLiteral("Alias"))},
                          {QStringLiteral("icon"), d.value(QStringLiteral("Icon"), QStringLiteral("bluetooth"))},
                          // Class only comes from classic (BR/EDR) devices; LE-only ones have none
                          {QStringLiteral("classic"), d.contains(QStringLiteral("Class"))},
                          {QStringLiteral("paired"), d.value(QStringLiteral("Paired"))},
                          {QStringLiteral("connected"), d.value(QStringLiteral("Connected"))},
                          {QStringLiteral("trusted"), d.value(QStringLiteral("Trusted"))},
                          {QStringLiteral("maker"), maker}};
            if (d.contains(QStringLiteral("RSSI"))) m[QStringLiteral("rssi")] = d.value(QStringLiteral("RSSI")).toInt();
            if (d.contains(QStringLiteral("TxPower"))) m[QStringLiteral("txPower")] = d.value(QStringLiteral("TxPower")).toInt();
            out << m;
        }
        return out;
    }
    Q_INVOKABLE void btPower(bool on)
    {
        if (m_adapter.isEmpty()) return;
        btAsync(m_adapter, QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Set"),
                {QStringLiteral("org.bluez.Adapter1"), QStringLiteral("Powered"), QVariant::fromValue(QDBusVariant(on))}, 10000);
    }
    Q_INVOKABLE void btScan(bool on)
    {
        if (m_adapter.isEmpty()) return;
        btAsync(m_adapter, QStringLiteral("org.bluez.Adapter1"), on ? QStringLiteral("StartDiscovery") : QStringLiteral("StopDiscovery"), {}, 10000, true);
    }
    // pair / connect / disconnect a device, or forget (remove) it; KDE's Bluetooth service
    // shows the PIN or confirmation prompt when a device asks for one
    Q_INVOKABLE void btDevice(const QString &path, const QString &what)
    {
        if (what == QStringLiteral("forget")) {
            btAsync(m_adapter, QStringLiteral("org.bluez.Adapter1"), QStringLiteral("RemoveDevice"), {QVariant::fromValue(QDBusObjectPath(path))}, 10000);
        } else if (what == QStringLiteral("pair")) {
            // trust it first, so it can reconnect by itself later (no reply needed)
            QDBusConnection::systemBus().asyncCall(msg(QStringLiteral("org.bluez"), path, QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Set"),
                {QStringLiteral("org.bluez.Device1"), QStringLiteral("Trusted"), QVariant::fromValue(QDBusVariant(true))}), 5000);
            btAsync(path, QStringLiteral("org.bluez.Device1"), QStringLiteral("Pair"), {}, 60000);
        } else {
            btAsync(path, QStringLiteral("org.bluez.Device1"), what == QStringLiteral("connect") ? QStringLiteral("Connect") : QStringLiteral("Disconnect"), {}, 30000);
        }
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

    void permCall(const QDBusPendingCall &call)
    {
        auto *w = new QDBusPendingCallWatcher(call, this);
        connect(w, &QDBusPendingCallWatcher::finished, this, [this, w] {
            QDBusPendingReply<> r = *w;
            Q_EMIT done(QStringLiteral("perm"), r.isError() ? 1 : 0, r.isError() ? r.error().message() : QString());
            w->deleteLater();
        });
    }
    ManagedObjects btObjects()
    {
        const QDBusConnection bus = QDBusConnection::systemBus();
        if (!running(bus, QStringLiteral("org.bluez"))) return ManagedObjects();
        QDBusReply<ManagedObjects> r = bus.call(msg(QStringLiteral("org.bluez"), QStringLiteral("/"), QStringLiteral("org.freedesktop.DBus.ObjectManager"),
                                                    QStringLiteral("GetManagedObjects")), QDBus::Block, 3000);
        return r.isValid() ? r.value() : ManagedObjects();
    }
    void btAsync(const QString &path, const QString &iface, const QString &method, const QVariantList &args, int timeout = 30000, bool quiet = false)
    {
        btCall(QDBusConnection::systemBus().asyncCall(msg(QStringLiteral("org.bluez"), path, iface, method, args), timeout), quiet);
    }
    // ends with done("bt", 0 or 1, message); a scan that is already running (or stopped) isn't an error
    void btCall(const QDBusPendingCall &call, bool quietIfInProgress = false)
    {
        auto *w = new QDBusPendingCallWatcher(call, this);
        connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, quietIfInProgress] {
            QDBusPendingReply<> r = *w;
            bool err = r.isError();
            if (err && quietIfInProgress && (r.error().name().endsWith(QStringLiteral("InProgress")) || r.error().name().endsWith(QStringLiteral("Failed"))))
                err = false;
            Q_EMIT done(QStringLiteral("bt"), err ? 1 : 0, err ? r.error().message() : QString());
            w->deleteLater();
        });
    }

    QString m_mode, m_edge, m_style, m_hiding, m_start, m_error, m_adapter;
    QHash<QString, QString> m_oui;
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
    qDBusRegisterMetaType<ManagedObjects>();
    qDBusRegisterMetaType<AppPermissions>();

    QCommandLineParser cli;
    cli.addHelpOption();
    cli.addOption({QStringLiteral("page"), QStringLiteral("Open this page: network, signals, display, sound, appearance, taskbar, login, defaults, apps, autostart, permissions, locking, region, spelling, datetime, daynight, about, power, users, session, mouse, keyboard, printers, notifications, storage, a11y"),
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
