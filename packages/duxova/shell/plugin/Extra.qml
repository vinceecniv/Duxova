import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// A row with one button that installs something and says how it went.
SettingsRow {
    id: root

    required property var page
    readonly property var words: page.words
    property bool once: true    // false: it can run again, and `done` comes from outside
    property bool button: true
    property bool done: false
    property string doneText: words.ready
    property var command: []
    property var openCommand: []
    property string buttonText: words.install
    property string input: ""
    property string linkText: ""  // a page to read before the button is pressed
    property string link: ""
    property string undoText: ""  // once it is done: a button that runs `command` again, which then has to undo it
    property string skipText: ""  // before it is done: a button for who does not want it
    property bool ready: true
    property bool coming: false  // chosen before the installation, and on its way
    property alias busy: runner.running
    property alias output: runner.output
    property string message: ""
    property bool problem: false
    signal finished
    signal skipped

    onBusyChanged: page.jobs += busy ? 1 : -1

    function run() {
        problem = false;
        message = "";
        runner.start(command, input);
    }

    // The window is closed: then a notification tells how it went.
    function tell() {
        if (!page.visible && message !== "")
            Quickshell.execDetached(["notify-send", "-a", "Duxova", "-i", "duxova-logo", title, message]);
    }

    Runner {
        id: runner
        onSucceeded: {
            if (root.once)
                root.done = true;
            root.message = root.doneText;
            root.finished();
            root.tell();
        }
        onFailed: text => {
            root.problem = text !== "";
            root.message = text === "" ? "" : /passphrase is not right/.test(text) ? root.words.pass_wrong : /too many wrong codes/.test(text) ? root.words.tpm_locked : root.words.failed.arg(text.replace(/^duxova(-snapshot)?: /, ""));
            root.tell();
        }
    }

    Runner {
        id: opener
    }

    supporting: Column {
        width: parent?.parent?.width ?? 0  // the slot itself is as wide as what is in it
        visible: root.message !== "" || runner.running || root.coming
        StyledText {
            width: parent.width
            text: runner.running ? root.words.busy : root.message || (root.coming ? root.words.extra_coming : "")
            color: root.problem ? root.page.errorColor : Theme.primary
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }
    }

    DButton {
        visible: root.link !== "" && !root.done
        variant: "text"
        text: root.linkText
        onClicked: Qt.openUrlExternally(root.link)
    }

    DButton {
        visible: root.skipText !== "" && !root.done && !runner.running
        variant: "text"
        text: root.skipText
        onClicked: root.skipped()
    }

    // Before the other button: a double click on "Turn on" must not turn it off.
    DButton {
        visible: root.undoText !== "" && root.done
        enabled: !runner.running
        variant: "text"
        text: root.undoText
        onClicked: root.run()
    }

    DButton {
        visible: root.button && (!root.done || root.openCommand.length > 0)
        enabled: root.ready && !runner.running && !root.coming
        busy: runner.running || root.coming
        variant: "tonal"
        text: root.done ? root.words.open : root.buttonText
        onClicked: root.done ? opener.start(root.openCommand) : root.run()
    }

    DIcon {
        visible: root.button && root.done && root.openCommand.length === 0
        name: "check_circle"
        size: Theme.iconSize
        color: Theme.primary
    }
}
