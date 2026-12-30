import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Services
import qs.Widgets
import "Words.js" as Words

Page {
    id: root

    readonly property var words: Words.forLocale(Qt.locale().name)
    property var snapshots: []
    property int booted: 0
    property bool loaded: false
    property int asking: 0       // the snapshot whose question is open
    property string question: "" // "restore" or "delete"
    property bool restored: false
    property string problem: ""

    title: words.snapshots_title
    property int jobs: 0
    property var space: null  // {used, free, own: {number: bytes}}
    property var info: null
    busy: runner.running || jobs > 0

    function describe(snapshot) {
        if (snapshot.type === "pre")
            return words.snap_before.arg(snapshot.description || "dnf");
        if (snapshot.cleanup === "timeline")
            return words.snap_automatic;
        if (snapshot.description === "Fresh installation")
            return words.snap_fresh;
        if (snapshot.description === "Manual snapshot")
            return words.snap_manual;
        const before = snapshot.description.match(/^Before rollback to (\d+)$/);
        return before ? words.snap_before_restore : snapshot.description || words.snap_manual;
    }

    function when(time) {
        const date = new Date(time * 1000);
        const today = new Date();
        const clock = date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
        return date.toDateString() === today.toDateString() ? words.today.arg(clock) : date.toLocaleDateString(Qt.locale(), Locale.LongFormat) + ", " + clock;
    }

    function size(bytes) {
        const unit = bytes >= 1e9 ? [1e9, "GB"] : [1e6, "MB"];
        return Number(bytes / unit[0]).toLocaleString(Qt.locale(), "f", bytes >= 1e9 && bytes < 1e11 ? 1 : 0) + " " + unit[1];
    }

    function act(args) {
        problem = "";
        runner.start(["pkexec", "/usr/bin/duxova-snapshot", ...args]);
    }

    function refresh() {
        if (!list.running)
            list.running = true;
        if (!measure.running)
            measure.running = true;
    }

    Process {
        id: measure
        running: true
        command: ["pkexec", "/usr/libexec/duxova/snapshot-space"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.space = JSON.parse(text);
                } catch (error) {
                    console.warn("snapshot-space:", error);
                }
            }
        }
    }

    Process {
        running: true
        command: ["duxova", "info"]
        stdout: StdioCollector {
            onStreamFinished: root.info = JSON.parse(text)
        }
    }

    Process {
        id: list
        running: true
        command: ["duxova-snapshot", "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.snapshots = data.snapshots;
                    root.booted = data.booted ?? 0;
                } catch (error) {
                    console.warn("duxova-snapshot list:", error);
                }
                root.loaded = true;
            }
        }
    }

    Runner {
        id: runner
        onSucceeded: {
            if (root.question === "restore")
                root.restored = true;
            root.asking = 0;
            root.question = "";
            root.refresh();
        }
        onFailed: text => root.problem = text === "" ? "" : root.words.failed.arg(text.replace(/^duxova-snapshot: /, ""))
    }

    SettingsCard {
        SettingsRow {
            iconName: root.restored ? "restart_alt" : "history"
            title: root.restored ? root.words.restored : root.booted ? root.words.snap_booted.arg(root.booted) : root.words.snapshots_title
            subtitle: root.words.snap_intro

            DButton {
                visible: !root.restored && !root.booted
                enabled: !runner.running
                busy: runner.running && root.question === ""
                iconName: "add"
                text: root.words.snap_new
                onClicked: {
                    root.asking = 0;
                    root.question = "";
                    root.act(["create"]);
                }
            }
            DButton {
                visible: root.booted > 0 && !root.restored
                enabled: !runner.running
                busy: runner.running
                text: root.words.restore
                onClicked: {
                    root.question = "restore";
                    root.act(["rollback", "--yes", String(root.booted)]);
                }
            }
            DButton {
                visible: root.restored
                text: root.words.restart
                onClicked: SessionService.reboot()
            }
        }

        SettingsRow {
            visible: root.space !== null || measure.running
            iconName: "hard_drive"
            title: root.words.space_title
            subtitle: root.space ? root.words.space_text.arg(root.size(root.space.used)).arg(root.size(root.space.free)) : root.words.space_busy
        }
    }

    SettingsCard {
        title: root.words.own_title
        visible: root.info !== null

        Extra {
            page: root
            iconName: "backup"
            title: root.words.backup_title
            subtitle: root.words.backup_text
            done: root.info?.backup_done === true
            command: ["flatpak", "install", "--noninteractive", "-y", "flathub", "org.gnome.World.PikaBackup"]
            openCommand: ["flatpak", "run", "org.gnome.World.PikaBackup"]
        }
    }

    StyledText {
        visible: root.problem !== ""
        width: parent.width
        text: root.problem
        color: Theme.error
        font.pixelSize: Theme.fontSizeMedium
        wrapMode: Text.WordWrap
    }

    SettingsCard {
        title: root.words.snap_list

        SettingsRow {
            visible: root.loaded && root.snapshots.length === 0
            title: root.words.snap_none
        }

        Repeater {
            model: root.snapshots

            SettingsRow {
                id: row
                required property var modelData
                readonly property bool open: root.asking === modelData.number

                iconName: modelData.type === "pre" ? "deployed_code_update" : modelData.cleanup === "timeline" ? "schedule" : "bookmark"
                title: root.describe(modelData)
                subtitle: root.when(modelData.time) + "  ·  #" + modelData.number

                DActionButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.number !== root.booted
                    enabled: !runner.running
                    iconName: "delete"
                    tooltipText: root.words.delete
                    onClicked: {
                        root.question = "delete";
                        root.asking = row.modelData.number;
                    }
                }
                DButton {
                    enabled: !runner.running && !root.restored
                    variant: "tonal"
                    text: root.words.restore
                    onClicked: {
                        root.question = "restore";
                        root.asking = row.modelData.number;
                    }
                }

                body: Column {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: row.open
                    height: visible ? implicitHeight : 0

                    StyledText {
                        width: parent.width
                        text: {
                            if (root.question !== "delete")
                                return root.words.ask_restore;
                            const own = root.space?.own[row.modelData.number];
                            return root.words.ask_delete + (own >= 1e6 ? " " + root.words.space_frees.arg(root.size(own)) : "");
                        }
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeMedium
                        wrapMode: Text.WordWrap
                    }
                    Row {
                        spacing: Theme.spacingS
                        DButton {
                            enabled: !runner.running
                            busy: runner.running
                            danger: root.question === "delete"
                            text: root.question === "delete" ? root.words.delete : root.words.restore
                            onClicked: root.act(root.question === "delete" ? ["delete", String(row.modelData.number)] : ["rollback", "--yes", String(row.modelData.number)])
                        }
                        DButton {
                            enabled: !runner.running
                            variant: "text"
                            text: root.words.cancel
                            onClicked: root.asking = 0
                        }
                    }
                }
            }
        }
    }

    SettingsCard {
        title: root.words.advanced

        SettingsRow {
            iconName: "build"
            title: "Btrfs Assistant"
            subtitle: root.words.advanced_text
            DButton {
                variant: "tonal"
                text: root.words.open
                onClicked: Quickshell.execDetached(["/usr/libexec/duxova/btrfs-assistant"])
            }
        }
    }
}
