import QtQuick
import Quickshell
import Quickshell.Io
import qs.Modules.Plugins

// Opens the windows: at the first login, from the launcher, or with `dms ipc call duxova welcome`.
PluginComponent {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/duxova/welcome-shown"

    function open(loader) {
        loader.active = true;
        loader.item.visible = true;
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
