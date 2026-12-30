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
            root.open(welcome);
            return "OK";
        }

        function snapshots(): string {
            root.open(snapshots);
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
        onTriggered: root.open(welcome)
    }

    LazyLoader {
        id: welcome
        Welcome {
            onClosed: welcome.active = false
            onSnapshotsRequested: root.open(snapshots)
        }
    }

    LazyLoader {
        id: snapshots
        Snapshots {
            onClosed: snapshots.active = false
        }
    }
}
