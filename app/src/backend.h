#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantMap>
#include <functional>

// The state behind the window: the warp engine's config file, the saved
// profiles, and whether the engine is running. Every change is written to
// ~/.config/warpchy/config.json, which the running engine reloads live, so the
// wallpaper is the preview. Drives, scenes, profiles and engine control go through the
// `omartrix` command so the app and the terminal can never disagree.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap settings READ settings NOTIFY settingsChanged)
    Q_PROPERTY(QStringList profiles READ profiles NOTIFY profilesChanged)
    Q_PROPERTY(bool engineRunning READ engineRunning NOTIFY engineRunningChanged)
    Q_PROPERTY(bool cliAvailable READ cliAvailable CONSTANT)
    Q_PROPERTY(bool followTheme READ followTheme NOTIFY systemChanged)
    Q_PROPERTY(bool autostart READ autostart NOTIFY systemChanged)
    Q_PROPERTY(bool keybindOn READ keybindOn NOTIFY systemChanged)
    Q_PROPERTY(QString keybindKey READ keybindKey NOTIFY systemChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)

public:
    // configDir and cli are injectable so tests never touch the user's files.
    explicit Backend(QObject *parent = nullptr, const QString &configDir = QString(), const QString &cli = QString());

    QVariantMap settings() const { return m_settings; }
    QStringList profiles() const { return m_profiles; }
    bool engineRunning() const { return m_engineRunning; }
    bool followTheme() const { return m_follow; }
    bool autostart() const { return m_autostart; }
    bool keybindOn() const { return m_keybindOn; }
    QString keybindKey() const { return m_keybindKey; }
    bool cliAvailable() const { return !m_cli.isEmpty(); }
    QString error() const { return m_error; }

    Q_INVOKABLE void setValue(const QString &key, const QVariant &value);
    Q_INVOKABLE void unsetValue(const QString &key);
    Q_INVOKABLE void resetDefaults();
    Q_INVOKABLE void applyDrive(const QString &drive);
    Q_INVOKABLE void applyScene(const QString &scene);
    Q_INVOKABLE void fireEffect(const QString &effect);
    Q_INVOKABLE void randomLook();
    Q_INVOKABLE void undoRandom();
    Q_INVOKABLE void setFollowTheme(bool on);
    Q_INVOKABLE void setAutostart(bool on);
    Q_INVOKABLE void setKeybind(bool on);
    Q_INVOKABLE void startEngine();
    Q_INVOKABLE void stopEngine();
    Q_INVOKABLE void tryScreensaver();
    Q_INVOKABLE void saveProfile(const QString &name);
    Q_INVOKABLE void loadProfile(const QString &name);
    Q_INVOKABLE void deleteProfile(const QString &name);
    Q_INVOKABLE void refresh();

    // Writes any pending change now; the window calls it when it closes.
    void flush();

signals:
    void settingsChanged();
    void profilesChanged();
    void engineRunningChanged();
    void systemChanged();
    void errorChanged();

private:
    void load();
    bool save();
    void scheduleSave();
    void loadProfiles();
    void runCli(const QStringList &args, std::function<void(int, const QString &)> done = nullptr);
    void setError(const QString &message);

    QString m_dir;
    QString m_configPath;
    QString m_cli;
    QVariantMap m_settings;
    QStringList m_profiles;
    bool m_engineRunning = false;
    bool m_follow = true, m_autostart = false, m_keybindOn = false;
    QString m_keybindKey;
    bool m_dirty = false;
    bool m_selfWrite = false;
    QString m_error;
    QTimer m_saveTimer;
    QFileSystemWatcher m_watcher;
};
