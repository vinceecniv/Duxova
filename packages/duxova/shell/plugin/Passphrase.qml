import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// Changes what is typed at startup to unlock the disk.
Column {
    id: root

    required property var page
    required property var job  // the row that leads here; it runs the command and keeps what it said
    readonly property var words: page.words
    readonly property bool differs: again.text !== "" && again.text !== fresh.text
    // The same rule as in the installer and Duxova Liftoff: a warning, and the choice is that of the user.
    readonly property bool weak: fresh.text !== "" && (fresh.text.length < 8 || (/^\d+$/.test(fresh.text) && fresh.text.length < 12) || new Set(fresh.text).size < 4)
    readonly property bool none: page.info.no_passphrase === true  // it was removed: there is no old one to ask for
    property bool removing: false
    readonly property bool ready: !job.busy && (none || old.text !== "") && fresh.text !== "" && again.text === fresh.text

    function clear() {
        for (const field of [old, fresh, again, last])
            field.text = "";
    }

    function start(action, input) {
        job.command = ["pkexec", "/usr/bin/duxova", "passphrase", action];
        job.doneText = action === "remove" ? words.pass_removed : words.pass_done;
        job.input = input;
        job.run();
        job.input = "";
        clear();
    }

    function submit() {
        if (ready)
            start("change", old.text + "\n" + fresh.text);
    }

    visible: page.sub === "passphrase"
    width: parent.width
    spacing: page.spacing
    onNoneChanged: removing = false
    onVisibleChanged: {
        clear();
        removing = false;
        job.message = "";
    }

    SettingsCard {
        SettingsRow {
            iconName: "warning"
            iconColor: root.page.errorColor
            title: root.none ? root.words.pass_open : root.words.pass_forget
            subtitle: root.none ? root.words.pass_open_text : root.words.pass_forget_text
        }
    }

    SettingsCard {
        SettingsRow {
            iconName: "password"
            subtitle: root.words.pass_about

            body: Column {
                x: root.page.textStart
                width: parent.width - x
                spacing: Theme.spacingM

                Secret {
                    id: old
                    visible: !root.none
                    enabled: !root.job.busy
                    placeholderText: root.words.pass_old
                    onAccepted: fresh.forceActiveFocus()
                }

                Secret {
                    id: fresh
                    enabled: !root.job.busy
                    placeholderText: root.words.pass_new
                    onAccepted: again.forceActiveFocus()
                }

                StyledText {
                    width: parent.width
                    visible: root.weak
                    text: root.words.pass_weak
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.page.errorColor
                    wrapMode: Text.WordWrap
                }

                Secret {
                    id: again
                    enabled: !root.job.busy
                    placeholderText: root.words.pass_again
                    isError: root.differs
                    onAccepted: root.submit()
                }

                StyledText {
                    width: parent.width
                    visible: text !== ""
                    text: root.job.busy ? root.words.busy : root.differs ? root.words.pass_differs : root.job.message
                    font.pixelSize: Theme.fontSizeSmall
                    color: !root.job.busy && (root.differs || root.job.problem) ? root.page.errorColor : Theme.primary
                    wrapMode: Text.WordWrap
                }

                DButton {
                    anchors.right: parent.right
                    enabled: root.ready
                    busy: root.job.busy
                    text: root.none ? root.words.pass_set : root.words.tpm_change
                    onClicked: root.submit()
                }
            }
        }
    }

    SettingsCard {
        visible: !root.none

        SettingsRow {
            iconName: "lock_open"
            title: root.words.pass_remove
            subtitle: root.words.pass_remove_text

            DButton {
                visible: !root.removing
                enabled: !root.job.busy
                variant: "tonal"
                text: root.words.delete
                onClicked: {
                    root.removing = true;
                    last.forceActiveFocus();
                }
            }

            body: Column {
                x: root.page.textStart
                width: parent.width - x
                spacing: Theme.spacingM
                visible: root.removing
                height: visible ? implicitHeight : 0

                Secret {
                    id: last
                    enabled: !root.job.busy
                    placeholderText: root.words.pass_old
                }

                Row {
                    anchors.right: parent.right
                    spacing: Theme.spacingS

                    DButton {
                        enabled: !root.job.busy
                        variant: "text"
                        text: root.words.cancel
                        onClicked: {
                            root.removing = false;
                            last.text = "";
                        }
                    }

                    DButton {
                        enabled: !root.job.busy && last.text !== ""
                        danger: true
                        backgroundColor: root.page.errorColor
                        text: root.words.delete
                        onClicked: root.start("remove", last.text)
                    }
                }
            }
        }
    }
}
