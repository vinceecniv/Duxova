import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Services
import qs.Widgets

// The page with the snapshots of the system, and the backup of the user's own files next to it.
Column {
    id: root

    required property var page
    readonly property var words: page.words
    readonly property var info: page.info
    property var snapshots: []
    property int booted: 0
    property bool loaded: false
    property int asking: 0       // the snapshot whose question is open
    property string question: "" // "details", "rename", "restore" or "delete"
    property bool restored: false
    property int changesOf: 0
    property var changes: null  // {updated: [[name, old, new]], added: [], removed: []}
    property string problem: ""

    property var space: null  // {used, free, own: {number: bytes}}

    width: parent?.width ?? 0
    spacing: page.spacing

    function describe(snapshot) {
        if (snapshot.named)
            return snapshot.description;
        if (snapshot.type === "pre")
            return words.snap_before.arg(snapshot.description.replace(/ -\S+/g, "") || "dnf");  // without the options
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

    // The first names; a big update has hundreds.
    function listed(names) {
        return names.slice(0, 15).join(", ") + (names.length > 15 ? " " + words.snap_more.arg(names.length - 15) : "");
    }

    function ask(number, about) {
        const closing = asking === number && question === about;
        asking = closing ? 0 : number;
        question = closing ? "" : about;
        problem = "";
        if (asking && about === "details" && changesOf !== number) {
            changes = null;
            changesOf = number;
            compare.running = false;
            compare.command = ["duxova-snapshot", "changes", String(number)];
            compare.running = true;
        }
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
        id: compare
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "")
                    root.changes = JSON.parse(text);
            }
        }
    }

    Process {
        id: measure
        running: true
        command: ["pkexec", "/usr/libexec/duxova/snapshot-space"]
        // First what was known, then the new numbers if it measures again.
        stdout: SplitParser {
            onRead: text => {
                try {
                    root.space = JSON.parse(text);
                } catch (error) {
                    console.warn("snapshot-space:", error);
                }
            }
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
        onRunningChanged: root.page.jobs += running ? 1 : -1
        onSucceeded: {
            if (root.question === "restore")
                root.restored = true;
            if (root.question === "rename") {
                root.question = "details";
            } else if (root.question !== "details") {
                root.asking = 0;
                root.question = "";
            }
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
            minHeight: SettingsMetrics.rowMinHeightTwoLine
            Accessible.description: measured.words

            // The subtitle of a row cannot have a color per dot. This is in exactly the same place.
            supporting: Item {
                width: measured.implicitWidth
                height: measured.implicitHeight - Theme.spacingXS
                Waiting {
                    id: measured
                    y: -Theme.spacingXS
                    waiting: root.space === null
                    words: root.space ? root.words.space_text.arg(root.size(root.space.used)).arg(root.size(root.space.free)) : root.words.space_busy
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }

    SettingsCard {
        title: root.words.own_title

        Extra {
            page: root.page
            iconName: "backup"
            title: root.words.backup_title
            subtitle: root.words.backup_text
            done: root.info?.backup_done === true
            coming: !done && root.page.coming.includes("backup")
            command: ["flatpak", "install", "--noninteractive", "-y", "flathub", "org.gnome.World.PikaBackup"]
            openCommand: ["flatpak", "run", "org.gnome.World.PikaBackup"]
        }
    }

    SettingsCard {
        visible: root.problem !== ""

        SettingsRow {
            iconName: "error"
            iconColor: root.page.errorColor
            subtitle: root.problem
            subtitleColor: root.page.errorColor
        }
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

                iconName: modelData.type === "pre" ? "deployed_code_update" : modelData.cleanup === "timeline" ? "schedule" : modelData.kept ? "keep" : "bookmark"
                title: root.describe(modelData)
                subtitle: root.when(modelData.time) + "  ·  #" + modelData.number + (modelData.kept ? "  ·  " + root.words.snap_kept : "")

                clickable: !runner.running
                onClicked: root.ask(row.modelData.number, row.open ? root.question : "details")
                Accessible.description: subtitle + ". " + root.words.snap_changes

                DIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: row.open ? "expand_less" : "expand_more"
                    size: Theme.iconSize
                    color: Theme.surfaceVariantText
                }
                DButton {
                    enabled: !runner.running && !root.restored
                    variant: "tonal"
                    text: root.words.restore
                    onClicked: root.ask(row.modelData.number, "restore")
                }

                body: Column {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: row.open
                    height: visible ? implicitHeight : 0

                    Column {
                        width: parent.width
                        spacing: Theme.spacingXS
                        visible: root.question === "details"

                        Waiting {
                            width: parent.width
                            waiting: !root.changes
                            words: {
                                const c = root.changes;
                                if (!c)
                                    return root.words.space_busy;
                                if (c.updated.length + c.added.length + c.removed.length === 0)
                                    return root.words.snap_unchanged;
                                return root.words.snap_since.arg(c.updated.length).arg(c.added.length).arg(c.removed.length);
                            }
                            color: Theme.surfaceText
                            font.pixelSize: Theme.fontSizeMedium
                            wrapMode: Text.WordWrap
                        }
                        Repeater {
                            model: root.changes ? [
                                ["upgrade", root.changes.updated.map(([name, before, after]) => name + " " + after)],
                                ["add_circle", root.changes.added],
                                ["do_not_disturb_on", root.changes.removed]
                            ].filter(([icon, names]) => names.length > 0) : []

                            Row {
                                required property var modelData
                                width: parent.width
                                spacing: Theme.spacingS
                                DIcon {
                                    id: kind
                                    name: parent.modelData[0]
                                    size: Theme.iconSizeSmall
                                    color: Theme.primary
                                }
                                StyledText {
                                    width: parent.width - kind.width - parent.spacing
                                    text: root.listed(parent.modelData[1])
                                    color: Theme.surfaceVariantText
                                    font.pixelSize: Theme.fontSizeSmall
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                    Flow {
                        width: parent.width
                        spacing: Theme.spacingS
                        visible: root.question === "details"

                        DButton {
                            enabled: !runner.running
                            variant: "tonal"
                            iconName: row.modelData.kept ? "keep_off" : "keep"
                            text: row.modelData.kept ? root.words.snap_unkeep : root.words.snap_keep
                            onClicked: root.act(["keep", String(row.modelData.number), row.modelData.kept ? "off" : "on"])
                        }
                        DButton {
                            enabled: !runner.running
                            variant: "tonal"
                            iconName: "edit"
                            text: root.words.snap_rename
                            onClicked: {
                                nameField.text = root.describe(row.modelData);
                                root.question = "rename";
                                nameField.forceActiveFocus();
                            }
                        }
                        DButton {
                            visible: row.modelData.number !== root.booted
                            enabled: !runner.running
                            variant: "text"
                            iconName: "delete"
                            text: root.words.delete
                            onClicked: root.question = "delete"
                        }
                    }
                    DTextField {
                        id: nameField
                        function save() {
                            if (text.trim() !== "" && !runner.running)
                                root.act(["rename", String(row.modelData.number), "--", text.trim()]);
                        }
                        width: parent.width
                        visible: root.question === "rename"
                        maximumLength: 60
                        onAccepted: save()
                    }

                    StyledText {
                        width: parent.width
                        visible: root.question === "restore" || root.question === "delete"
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
                        visible: root.question !== "details"
                        DButton {
                            enabled: !runner.running
                            busy: runner.running
                            danger: root.question === "delete"
                            backgroundColor: danger ? root.page.errorColor : Theme.buttonBg
                            text: root.question === "delete" ? root.words.delete : root.question === "rename" ? root.words.snap_save : root.words.restore
                            onClicked: root.question === "rename" ? nameField.save() : root.act(root.question === "delete" ? ["delete", String(row.modelData.number)] : ["rollback", "--yes", String(row.modelData.number)])
                        }
                        DButton {
                            enabled: !runner.running
                            variant: "text"
                            text: root.words.cancel
                            onClicked: root.ask(row.modelData.number, root.question === "restore" ? "restore" : "details")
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
