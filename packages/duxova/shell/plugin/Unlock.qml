import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// How the security chip unlocks the disk: what each way protects against, and which one suits this computer.
Column {
    id: root

    required property var page
    required property var job  // the row that leads here; it runs the command and keeps what it said
    readonly property var words: page.words
    readonly property var info: page.info
    property string mode: "pin"
    readonly property bool autoPossible: info.secure_boot === true && info.tpm_measures === true && !info.auto_login
    readonly property bool ready: !job.busy && passphrase.text !== "" && (mode === "auto" ? autoPossible : pin.text.length >= 6)

    function start(action, input) {
        job.command = ["pkexec", "/usr/bin/duxova", "tpm", action];
        job.input = input;
        job.run();
        job.input = "";
        clear();
    }

    function clear() {
        passphrase.text = "";
        pin.text = "";
    }

    function submit() {
        if (ready)
            start(mode, passphrase.text + (mode === "pin" ? "\n" + pin.text : ""));
    }

    visible: page.sub === "unlock"
    width: parent.width
    spacing: page.spacing
    onVisibleChanged: {
        clear();
        job.message = "";
        mode = info.tpm_mode || "pin";
    }

    component Point: Row {
        property bool good: true
        property alias text: label.text
        width: parent.width - x
        spacing: Theme.spacingS
        DIcon {
            id: mark
            name: parent.good ? "check_circle" : "cancel"
            size: Theme.iconSizeSmall
            color: parent.good ? Theme.primary : root.page.errorColor
        }
        StyledText {
            id: label
            width: parent.width - mark.width - parent.spacing
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceText
            wrapMode: Text.WordWrap
        }
    }

    component Way: SettingsRow {
        id: way
        required property string value
        property string badge: ""
        property alias points: list.data
        iconName: root.mode === value ? "radio_button_checked" : "radio_button_unchecked"
        clickable: !root.job.busy
        onClicked: root.mode = value
        Accessible.role: Accessible.RadioButton
        Accessible.checked: root.mode === value

        DBadge {
            anchors.verticalCenter: parent.verticalCenter
            visible: way.badge !== ""
            text: way.badge
        }

        body: Column {
            id: list
            x: root.page.textStart
            width: parent.width - x
            spacing: Theme.spacingS
        }
    }

    SettingsCard {
        SettingsRow {
            iconName: root.info.portable ? "laptop_mac" : "desktop_windows"
            subtitle: root.info.portable ? root.words.tpm_laptop : root.words.tpm_desktop
        }
    }

    SettingsCard {
        Way {
            value: "pin"
            title: root.words.tpm_pin
            subtitle: root.words.tpm_pin_text
            badge: root.info.portable ? root.words.tpm_recommended : ""
            points: [
                Point {
                    text: root.words.tpm_disk
                },
                Point {
                    text: root.words.tpm_theft_pin
                }
            ]
        }

        Way {
            value: "auto"
            title: root.words.tpm_auto
            subtitle: root.info.secure_boot === false ? root.words.tpm_secure_boot : root.info.tpm_measures === false ? root.words.tpm_blind : root.info.auto_login ? root.words.login_unsafe : root.words.tpm_auto_text
            points: [
                Point {
                    text: root.words.tpm_disk
                },
                Point {
                    good: false
                    text: root.words.tpm_theft_auto
                }
            ]
        }
    }

    SettingsCard {
        SettingsRow {
            visible: root.mode === "pin"
            iconName: "dialpad"
            title: root.words.tpm_new
            subtitle: root.words.tpm_new_text

            body: Secret {
                id: pin
                x: root.page.textStart
                width: parent.width - x
                enabled: !root.job.busy
                onAccepted: passphrase.forceActiveFocus()
            }
        }

        SettingsRow {
            iconName: "key"
            title: root.words.tpm_confirm
            subtitle: root.words.tpm_confirm_text

            body: Column {
                x: root.page.textStart
                width: parent.width - x
                spacing: Theme.spacingM

                Secret {
                    id: passphrase
                    enabled: !root.job.busy
                    onAccepted: root.submit()
                }

                StyledText {
                    width: parent.width
                    visible: text !== ""
                    text: root.job.busy ? root.words.busy : root.job.message
                    font.pixelSize: Theme.fontSizeSmall
                    color: root.job.problem ? root.page.errorColor : Theme.primary
                    wrapMode: Text.WordWrap
                }

                Row {
                    anchors.right: parent.right
                    spacing: Theme.spacingS

                    DButton {
                        visible: !!root.info.tpm_mode
                        enabled: !root.job.busy
                        variant: "text"
                        text: root.words.tpm_off
                        onClicked: root.start("off", "")
                    }

                    DButton {
                        enabled: root.ready
                        busy: root.job.busy
                        text: root.info.tpm_mode ? root.words.tpm_change : root.words.enable
                        onClicked: root.submit()
                    }
                }
            }
        }

        SettingsRow {
            iconName: "info"
            subtitle: root.words.tpm_note
        }
    }
}
