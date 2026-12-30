import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// A row with one button that installs something and says how it went.
SettingsRow {
    id: root

    required property var words
    property bool done: false
    property string doneText: ""
    property var command: []
    property var openCommand: []
    property string buttonText: words.install
    property string input: ""
    property bool ready: true
    property alias busy: runner.running
    property alias output: runner.output
    property string message: ""
    property bool problem: false
    signal finished

    subtitleColor: problem ? Theme.error : supportingContentColor

    function run() {
        problem = false;
        message = "";
        runner.start(command, input);
    }

    Runner {
        id: runner
        onSucceeded: {
            root.done = true;
            root.message = root.doneText;
            root.finished();
        }
        onFailed: text => {
            root.problem = text !== "";
            root.message = text === "" ? "" : root.words.failed.arg(text.replace(/^duxova(-snapshot)?: /, ""));
        }
    }

    Runner {
        id: opener
    }

    supporting: Column {
        width: parent?.width ?? 0
        visible: root.message !== "" || runner.running
        StyledText {
            width: parent.width
            text: runner.running ? root.words.busy : root.message
            color: root.problem ? Theme.error : Theme.primary
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }
    }

    DButton {
        visible: !root.done || root.openCommand.length > 0
        enabled: root.ready && !runner.running
        busy: runner.running
        variant: "tonal"
        text: root.done ? root.words.open : root.buttonText
        onClicked: root.done ? opener.start(root.openCommand) : root.run()
    }

    DIcon {
        visible: root.done && root.openCommand.length === 0
        name: "check_circle"
        size: Theme.iconSize
        color: Theme.primary
    }
}
