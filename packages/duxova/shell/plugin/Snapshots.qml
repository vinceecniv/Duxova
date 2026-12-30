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
    busy: runner.running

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

    function act(args) {
        problem = "";
        runner.start(["pkexec", "/usr/bin/duxova-snapshot", ...args]);
    }

    function refresh() {
        if (!list.running)
            list.running = true;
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
                        text: root.question === "delete" ? root.words.ask_delete : root.words.ask_restore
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
