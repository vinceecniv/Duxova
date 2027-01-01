import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets
import "Words.js" as Words

// Before the installation: the code of a stick of Duxova Liftoff. Without it the installer asks everything.
Page {
    id: root

    readonly property var words: Words.forLocale(Qt.locale().name)
    readonly property string typed: field.text.replace(/[\s-]/g, "").toUpperCase()
    property string problem: ""
    property bool opened: false

    title: words.window_name
    preferredWidth: 640
    preferredHeight: 340
    busy: opener.running

    function submit() {
        if (typed.length !== 8 || busy)
            return;
        problem = "";
        opener.start(["sudo", "-n", "/usr/libexec/duxova/answers", "open"], typed);
    }

    onVisibleChanged: {
        if (visible)
            Qt.callLater(() => field.forceActiveFocus());
        else if (!opened)
            Quickshell.execDetached(["sudo", "-n", "/usr/libexec/duxova/answers", "skip"]);
    }

    Runner {
        id: opener
        onSucceeded: {
            root.opened = true;
            root.visible = false;
        }
        onFailed: message => {
            root.problem = message === "wrong code" ? root.words.code_wrong : root.words.failed.arg(message);
            field.forceActiveFocus();
        }
    }

    SettingsCard {
        SettingsRow {
            iconName: "lock"
            title: root.words.code_title
            subtitle: root.words.code_text

            body: Column {
                x: Theme.iconSize + Theme.spacingL
                width: parent.width - x
                spacing: Theme.spacingM

                DTextField {
                    id: field
                    width: parent.width
                    enabled: !root.busy
                    placeholderText: "ABCD-2345"
                    hidePlaceholderOnFocus: false
                    Accessible.name: root.words.code_title
                    onTextChanged: root.problem = ""
                    onAccepted: root.submit()
                }

                StyledText {
                    width: parent.width
                    visible: root.problem !== ""
                    text: root.problem
                    color: root.errorColor
                    wrapMode: Text.Wrap
                }

                Flow {
                    width: parent.width
                    spacing: Theme.spacingS
                    layoutDirection: Qt.RightToLeft

                    DButton {
                        iconName: "lock_open"
                        enabled: root.typed.length === 8 && !root.busy
                        text: root.words.code_open
                        onClicked: root.submit()
                    }

                    DButton {
                        variant: "tonal"
                        enabled: !root.busy
                        text: root.words.code_skip
                        onClicked: root.closed()
                    }
                }
            }
        }
    }
}
