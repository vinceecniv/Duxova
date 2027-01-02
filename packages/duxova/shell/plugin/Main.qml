import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Services
import "Words.js" as Words

// Opens the window: at the first login, from the launcher, or with `dms ipc call duxova welcome`.
PluginComponent {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/duxova/welcome-shown"

    function open(loader) {
        loader.active = true;
        loader.item.visible = true;
    }

    // Who looked at the certificate in the first tour goes on behind its first page: with the button of the
    // notification, or by opening the window.
    property bool tourWaits: false
    function resumeTour() {
        tourWaits = false;
        tourNotifier.running = false;
        welcomeLoader.active = true;
        welcomeLoader.item.guided = true;
        welcomeLoader.item.go(1);
        open(welcomeLoader);
    }

    Process {
        id: tourNotifier
        readonly property var words: Words.forLocale(Qt.locale().name)
        command: ["notify-send", "-a", "Duxova", "-i", "duxova-logo", "-A", "go=" + words.tour_button, "--", words.tour_title, words.tour_text]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "go" && root.tourWaits)
                    root.resumeTour();
            }
        }
    }

    // Our window belongs to the process of Dux Shell, so the dock and the bar would show its icon. They look up the
    // icon of Dux Shell's own windows by title in coreApps; let that search find ours too. The list itself stays as it
    // is, or the launcher would show it twice.
    function nameWindows() {
        const words = Words.forLocale(Qt.locale().name);
        const ours = [{
                name: words.window_name,
                icon: "duxova-logo",
                comment: "", action: "", categories: [],
                builtInPluginId: "duxova_welcome"
            }];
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
            if (root.tourWaits)
                root.resumeTour();
            else
                root.open(welcomeLoader);
            return "OK";
        }

        // In the live session, for answers on the stick that are encrypted; see live/start-installer.
        function code(): string {
            root.open(codeLoader);
            return "OK";
        }

        function snapshots(): string {
            root.open(welcomeLoader);
            welcomeLoader.item.go(welcomeLoader.item.snapshotsStep);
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
        onTriggered: {
            welcomeLoader.active = true;
            welcomeLoader.item.guided = true;  // before it is shown: it is another size
            root.open(welcomeLoader);
        }
    }

    // Open GTK 3 apps follow light and dark only after "Apply GTK colors" of Dux Settings; see desktop/gtk3-theme-due.
    Timer {
        running: Theme.matugenAvailable
        interval: 4000
        onTriggered: gtkCheck.running = true
    }

    // A new user has no colors yet after those seconds.
    Connections {
        target: Theme
        function onMatugenCompleted() {
            gtkCheck.running = true;
        }
    }

    Process {
        id: gtkCheck
        command: ["/usr/libexec/duxova/gtk3-theme-due"]
        onExited: code => {
            if (code !== 0)
                return;
            gtkQuiet.start();
            Theme.applyGtkColors();
        }
    }

    Timer {
        id: gtkQuiet
        interval: 5000
    }

    Binding {
        target: Theme
        property: "matugenToastSuppressed"
        value: true
        when: gtkQuiet.running
    }

    // At most one message per login, about something that changed or that needs an action; see desktop/user-update.
    Timer {
        running: Quickshell.env("USER") !== "liveuser"
        interval: 10000
        onTriggered: noticeReader.running = true
    }

    Process {
        id: noticeReader
        command: ["sh", "-c", '[ -e "$1" ] || { touch "$1"; exec /usr/libexec/duxova/user-update notices; }', "sh", Quickshell.env("XDG_RUNTIME_DIR") + "/duxova-notice"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "")
                    return;
                const notices = JSON.parse(text);
                const notice = notices.list.find(n => n.id === notices.notify);
                if (!notice)
                    return;
                const words = Words.forLocale(Qt.locale().name);
                const name = "notice_" + notice.id;
                notifier.run = notice.run ?? [];
                notifier.command = ["notify-send", "-a", "Duxova", "-i", "duxova-logo", "-u", notice.level === "action" ? "critical" : "normal",
                    ...(notice.run ? ["-A", "run=" + words[name + "_button"]] : []), "--", words[name + "_title"], words[name + "_text"]];
                notifier.running = true;
                Quickshell.execDetached(["/usr/libexec/duxova/user-update", "seen", notice.id]);
            }
        }
    }

    Process {
        id: notifier
        property var run: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "run")
                    Quickshell.execDetached(notifier.run);
            }
        }
    }

    // A closed window is only hidden while it still runs something: without it the command would lose its output
    // and stop halfway.
    function unload(loader) {
        if (loader.item && !loader.item.visible && !loader.item.busy)
            loader.active = false;
    }

    LazyLoader {
        id: codeLoader
        Code {
            onVisibleChanged: Qt.callLater(root.unload, codeLoader)
            onBusyChanged: Qt.callLater(root.unload, codeLoader)
        }
    }

    LazyLoader {
        id: welcomeLoader
        Welcome {
            onPaused: {
                root.tourWaits = true;
                tourNotifier.running = true;
            }
            onVisibleChanged: Qt.callLater(root.unload, welcomeLoader)
            onBusyChanged: Qt.callLater(root.unload, welcomeLoader)
        }
    }
}
