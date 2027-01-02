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
    readonly property bool whole: typed.length === 8 || typed.length === 12
    property string problem: ""
    property bool opened: false

    title: words.window_name
    preferredWidth: 640
    preferredHeight: 340
    busy: opener.running

    // As Liftoff shows it, also for who types small letters and no dashes. The cursor stays behind the same letter.
    function tidy() {
        const clean = text => text.toUpperCase().replace(/[^A-Z0-9]/g, "");
        const letters = clean(field.text).slice(0, 12);
        const tidied = letters.replace(/(.{4})(?=.)/g, "$1-");
        if (tidied === field.text)
            return;
        const before = Math.min(clean(field.text.slice(0, field.cursorPosition)).length, letters.length);
        field.text = tidied;
        field.cursorPosition = before + Math.max(0, Math.ceil(before / 4) - 1);
    }

    function submit() {
        if (!whole || busy)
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
                    font.family: Theme.monoFontFamily  // as Liftoff shows it: no two letters look alike
                    Accessible.name: root.words.code_title
                    onTextChanged: {
                        root.problem = "";
                        if (!composing)
                            root.tidy();
                    }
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
                        enabled: root.whole && !root.busy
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
