import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Services
import "Words.js" as Words

// Opens the windows: at the first login, from the launcher, or with `dms ipc call duxova welcome`.
PluginComponent {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/duxova/welcome-shown"

    function open(loader) {
        loader.active = true;
        loader.item.visible = true;
    }

    // Our windows belong to the process of Dux Shell, so the dock and the bar would show its icon. They look up the
    // icon of Dux Shell's own windows by title in coreApps; let that search find ours too. The list itself stays as it
    // is, or the launcher would show them twice.
    function nameWindows() {
        const words = Words.forLocale(Qt.locale().name);
        const ours = [["welcome", words.window_name, "duxova-logo"], ["snapshots", words.snapshots_title, "duxova-snapshots"]].map(([id, name, icon]) => ({
                    name: name,
                    icon: icon,
                    comment: "", action: "", categories: [],
                    builtInPluginId: "duxova_" + id
                }));
        const apps = AppSearchService.coreApps;
        if (Array.isArray(apps))
            Object.defineProperty(apps, "find", {
                configurable: true,
                value: test => Array.prototype.find.call(apps, test) ?? ours.find(test)
            });
    }

    Component.onCompleted: nameWindows()
    Connections {
        target: AppSearchService
        ignoreUnknownSignals: true
        function onCoreAppsChanged() {
            root.nameWindows();
        }
    }

    // The login screen asks which window manager only when there is a choice. This turns the switch in Settings >
    // Greeter > Session, and only when a second one comes or the last but one goes, so a choice of the user stays.
    FolderListModel {
        id: sessions
        folder: "file:///usr/share/wayland-sessions"
        nameFilters: ["*.desktop"]
        showDirs: false
        onCountChanged: sessionTimer.restart()
        onStatusChanged: sessionTimer.restart()
    }

    Timer {
        id: sessionTimer
        interval: 3000  // an update of a package takes its file away for a moment
        onTriggered: {
            if (sessions.status !== FolderListModel.Ready || sessions.count === 0)
                return;
            const choice = sessions.count > 1;
            if (PluginService.loadPluginState("duxova", "sessionChoice", null) === choice)
                return;
            const widgets = SettingsData.greeterWidgetInstances || [];
            if (!widgets.some(widget => widget.widgetType === "greeterSession"))
                return;
            SettingsData.set("greeterWidgetInstances", widgets.map(widget => widget.widgetType === "greeterSession" ? Object.assign({}, widget, {
                    enabled: choice
                }) : widget));
            PluginService.savePluginState("duxova", "sessionChoice", choice);
        }
    }

    IpcHandler {
        target: "duxova"

        function welcome(): string {
            root.open(welcomeLoader);
            return "OK";
        }

        function snapshots(): string {
            root.open(snapshotsLoader);
            return "OK";
        }
    }

    Process {
        running: Quickshell.env("USER") !== "liveuser"
        command: ["sh", "-c", '[ ! -e "$1" ] && install -D /dev/null "$1"', "sh", root.stateFile]
        onExited: code => {
            if (code === 0)
                firstTime.start();
        }
    }

    Timer {
        id: firstTime
        interval: 2500
        onTriggered: root.open(welcomeLoader)
    }

    // A closed window is only hidden while it still runs something: without it the command would lose its output
    // and stop halfway.
    function unload(loader) {
        if (loader.item && !loader.item.visible && !loader.item.busy)
            loader.active = false;
    }

    // Not called "welcome" and "snapshots": a property with that name in the window would win from the id.
    LazyLoader {
        id: welcomeLoader
        Welcome {
            onVisibleChanged: Qt.callLater(root.unload, welcomeLoader)
            onBusyChanged: Qt.callLater(root.unload, welcomeLoader)
            onSnapshotsRequested: root.open(snapshotsLoader)
        }
    }

    LazyLoader {
        id: snapshotsLoader
        Snapshots {
            onVisibleChanged: Qt.callLater(root.unload, snapshotsLoader)
            onBusyChanged: Qt.callLater(root.unload, snapshotsLoader)
        }
    }
}
