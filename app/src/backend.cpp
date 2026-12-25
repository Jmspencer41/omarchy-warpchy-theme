#include "backend.h"
#include <QRegularExpression>

#include <QCoreApplication>
#include <QDir>
#include <QEventLoopLocker>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QSaveFile>
#include <QStandardPaths>

namespace {
// Profile names become file names, so only a plain word is accepted.
bool validName(const QString &name) {
    static const QRegularExpression ok("^[A-Za-z0-9][A-Za-z0-9 _.-]{0,40}$");
    return ok.match(name).hasMatch() && !name.contains("..");
}

QString findCli() {
    if (const QString env = qEnvironmentVariable("WARPCHY_BIN"); !env.isEmpty())
        return QFileInfo(env).isExecutable() ? env : QString();
    if (const QString onPath = QStandardPaths::findExecutable("warpchy"); !onPath.isEmpty())
        return onPath;
    // A run from the repository's build/ directory.
    const QString sibling = QDir(QCoreApplication::applicationDirPath()).absoluteFilePath("../../bin/warpchy");
    return QFileInfo(sibling).isExecutable() ? QFileInfo(sibling).canonicalFilePath() : QString();
}
}

Backend::Backend(QObject *parent, const QString &configDir, const QString &cli) : QObject(parent) {
    m_dir = configDir.isEmpty() ? QDir::homePath() + "/.config/warpchy" : configDir;
    m_configPath = m_dir + "/config.json";
    m_cli = cli.isNull() ? findCli() : cli;
    QDir().mkpath(m_dir + "/profiles");

    // Many slider moves in a row become one write.
    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(120);
    connect(&m_saveTimer, &QTimer::timeout, this, [this] { save(); });

    // The terminal command and the app edit the same file; follow its changes.
    m_watcher.addPath(m_dir);
    if (QFile::exists(m_configPath))
        m_watcher.addPath(m_configPath);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, [this](const QString &path) {
        if (!m_selfWrite) load();
        if (!m_watcher.files().contains(path) && QFile::exists(path)) m_watcher.addPath(path);
    });
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] {
        if (QFile::exists(m_configPath) && !m_watcher.files().contains(m_configPath)) {
            m_watcher.addPath(m_configPath);
            if (!m_selfWrite) load();
        }
        loadProfiles();
    });

    load();
    loadProfiles();
    refresh();
}

void Backend::load() {
    QFile file(m_configPath);
    QVariantMap next;
    if (file.open(QIODevice::ReadOnly)) {
        QJsonParseError parseError;
        const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &parseError);
        if (parseError.error == QJsonParseError::NoError && doc.isObject())
            next = doc.object().toVariantMap();
        else
            setError(tr("The settings file could not be read, so defaults are shown."));
    }
    if (next != m_settings) {
        m_settings = next;
        emit settingsChanged();
    }
}

bool Backend::save() {
    m_saveTimer.stop();
    if (!m_dirty) return true;
    // Atomic: a failed write leaves the old file whole.
    QSaveFile file(m_configPath);
    file.setDirectWriteFallback(false);
    if (!file.open(QIODevice::WriteOnly)) {
        setError(tr("Settings could not be saved: %1").arg(file.errorString()));
        return false;
    }
    file.write(QJsonDocument(QJsonObject::fromVariantMap(m_settings)).toJson(QJsonDocument::Indented));
    m_selfWrite = true;
    const bool ok = file.commit();
    // The watcher fires after this returns; clear the flag once it has.
    QTimer::singleShot(300, this, [this] { m_selfWrite = false; });
    if (!ok) { setError(tr("Settings could not be saved: %1").arg(file.errorString())); return false; }
    m_dirty = false;
    return true;
}

void Backend::flush() { save(); }

void Backend::scheduleSave() { m_dirty = true; m_saveTimer.start(); }

void Backend::setValue(const QString &key, const QVariant &value) {
    if (m_settings.value(key) == value && m_settings.contains(key)) return;
    m_settings.insert(key, value);
    emit settingsChanged();
    scheduleSave();
}

void Backend::unsetValue(const QString &key) {
    if (!m_settings.contains(key)) return;
    m_settings.remove(key);
    emit settingsChanged();
    scheduleSave();
}

void Backend::resetDefaults() {
    m_settings.clear();
    emit settingsChanged();
    m_dirty = true;
    save();
}

void Backend::setError(const QString &message) {
    if (m_error == message) return;
    m_error = message;
    emit errorChanged();
}

void Backend::runCli(const QStringList &args, std::function<void(int, const QString &)> done) {
    if (m_cli.isEmpty()) {
        setError(tr("The warpchy command was not found. Run the installer or add it to your PATH."));
        return;
    }
    // Written changes must be on disk before the command reads them.
    save();
    auto *proc = new QProcess(this);
    // Closing the window must not cut a running command short.
    auto *lock = new QEventLoopLocker;
    connect(proc, &QProcess::finished, this, [this, proc, lock, done](int code, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(proc->readAllStandardOutput()).trimmed();
        if (code != 0) setError(QString::fromUtf8(proc->readAllStandardError()).trimmed());
        else setError(QString());
        if (done) done(code, out);
        proc->deleteLater();
        delete lock;
    });
    connect(proc, &QProcess::errorOccurred, this, [this, proc, lock](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) { setError(tr("The warpchy command could not be started.")); proc->deleteLater(); delete lock; }
    });
    proc->start(m_cli, args);
}

void Backend::refresh() {
    runCli({"status"}, [this](int, const QString &out) {
        const bool running = out.contains("Engine: running");
        if (running != m_engineRunning) { m_engineRunning = running; emit engineRunningChanged(); }
        // The rest of `warpchy status`: Autostart: on, Follow: on, Keybinding: SUPER + ALT + W opens ...
        const bool autostart = out.contains("Autostart: on");
        const bool follow = !out.contains("Follow: off");
        static const QRegularExpression key("Keybinding: (.+?) opens");
        const auto match = key.match(out);
        const QString keyName = match.hasMatch() ? match.captured(1) : QString();
        const bool keyOn = out.contains("Keybinding:") && !out.contains("Keybinding: off");
        if (autostart != m_autostart || follow != m_follow || keyName != m_keybindKey || keyOn != m_keybindOn) {
            m_autostart = autostart; m_follow = follow; m_keybindKey = keyName; m_keybindOn = keyOn;
            emit systemChanged();
        }
    });
}

// Drives and scenes are bundles of settings and live in the repository, so they go through the
// command, which also recolors the whole Omarchy theme for a drive.
void Backend::applyDrive(const QString &drive) {
    static const QStringList known{"hyperspace", "warp", "redshift", "tachyon", "amber", "verdant", "neon", "void"};
    if (!known.contains(drive)) return;
    runCli({"drive", drive}, [this](int, const QString &) { load(); });
}

void Backend::applyScene(const QString &scene) {
    static const QStringList known{"hyperspace", "warp", "wormhole", "stream", "ascent", "reverse", "drift", "eclipse"};
    if (!known.contains(scene)) return;
    runCli({"scene", scene}, [this](int, const QString &) { load(); });
}

// Fires an effect on the real wallpaper (the preview plays its own copy).
void Backend::fireEffect(const QString &effect) {
    static const QStringList known{"jump", "pulse", "flash", "shake", "dropout", "alert", "engage", "disengage"};
    if (!known.contains(effect) || !m_engineRunning) return;
    runCli({effect});
}

// The command reads the variance, locks and schedule from the config file, so write any pending change first.
void Backend::randomLook() { flush(); runCli({"random"}, [this](int, const QString &) { load(); }); }
void Backend::undoRandom() { flush(); runCli({"random", "--undo"}, [this](int, const QString &) { load(); }); }
void Backend::setFollowTheme(bool on) { runCli({"follow", on ? "on" : "off"}, [this](int, const QString &) { refresh(); }); }
void Backend::setAutostart(bool on) { runCli({"autostart", on ? "on" : "off"}, [this](int, const QString &) { refresh(); }); }
void Backend::setKeybind(bool on) { runCli({"keybind", on ? "on" : "off"}, [this](int, const QString &) { refresh(); }); }

void Backend::startEngine() { runCli({"start"}, [this](int, const QString &) { refresh(); }); }
void Backend::tryScreensaver() { runCli({"screensaver", "start"}); }
void Backend::stopEngine() { runCli({"stop"}, [this](int, const QString &) { refresh(); }); }

void Backend::loadProfiles() {
    QStringList names;
    for (const QString &f : QDir(m_dir + "/profiles").entryList({"*.json"}, QDir::Files, QDir::Name))
        names << f.chopped(5);
    if (names != m_profiles) { m_profiles = names; emit profilesChanged(); }
}

void Backend::saveProfile(const QString &name) {
    const QString n = name.trimmed();
    if (!validName(n)) { setError(tr("Use letters, numbers, spaces, dashes or dots for a profile name.")); return; }
    runCli({"profile", "save", n}, [this](int, const QString &) { loadProfiles(); });
}

void Backend::loadProfile(const QString &name) {
    if (!m_profiles.contains(name)) return;
    runCli({"profile", "load", name}, [this](int, const QString &) { load(); });
}

void Backend::deleteProfile(const QString &name) {
    if (!m_profiles.contains(name)) return;
    runCli({"profile", "delete", name}, [this](int, const QString &) { loadProfiles(); });
}
