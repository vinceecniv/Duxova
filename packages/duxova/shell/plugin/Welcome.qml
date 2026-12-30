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
    property var info: ({})
    readonly property bool known: info.tpm !== undefined
    property var languages: []
    signal snapshotsRequested

    title: words.welcome_title

    Process {
        running: true
        command: ["duxova", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (error) {
                    console.warn("duxova info:", error);
                }
            }
        }
    }

    DShapeHero {
        id: hero
        width: parent.width

        Column {
            width: parent.width
            spacing: Theme.spacingS

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 88
                height: 88
                sourceSize: Qt.size(176, 176)
                source: "file:///usr/share/duxova/logo/" + (Theme.isLightMode ? "duxova-logo-light.svg" : "duxova-logo.svg")
            }

            StyledText {
                width: parent.width
                text: root.words.welcome_title
                font.pixelSize: Theme.fontSizeXXLarge
                font.weight: Theme.fontWeightBold
                color: hero.contentColor
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            StyledText {
                width: parent.width
                text: root.words.welcome_text
                font.pixelSize: Theme.fontSizeMedium
                color: hero.contentColor
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }

    SettingsCard {
        title: root.words.keys_title

        SettingsRow {
            body: Column {
                width: parent.width
                spacing: Theme.spacingM

                Grid {
                    id: keys
                    width: parent.width
                    columns: 2
                    columnSpacing: Theme.spacingL
                    rowSpacing: Theme.spacingM

                    Repeater {
                        model: [["␣", "key_apps"], ["T", "key_terminal"], ["Q", "key_close"], [",", "key_settings"], ["V", "key_clipboard"], [".", "key_emoji"]]

                        Row {
                            id: key
                            required property var modelData
                            width: (keys.width - keys.columnSpacing) / 2
                            spacing: Theme.spacingXS

                            DKeycap {
                                id: mod
                                text: "Super"
                            }
                            DKeycap {
                                id: letter
                                text: key.modelData[0]
                            }
                            StyledText {
                                width: key.width - mod.width - letter.width - Theme.spacingS - Theme.spacingXS * 2
                                leftPadding: Theme.spacingS
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.words[key.modelData[1]]
                                font.pixelSize: Theme.fontSizeMedium
                                color: Theme.surfaceText
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                DButton {
                    visible: KeybindsService.cheatsheetProvider !== ""
                    variant: "tonal"
                    iconName: "keyboard"
                    text: root.words.all_keys
                    onClicked: Quickshell.execDetached(["dms", "ipc", "call", "keybinds", "toggle", KeybindsService.cheatsheetProvider])
                }
            }
        }
    }

    SettingsCard {
        title: root.words.look_title

        SettingsToggleRow {
            iconName: "dark_mode"
            text: root.words.look_dark
            checked: !Theme.isLightMode
            onToggled: Theme.toggleLightMode()
        }

        SettingsRow {
            iconName: "palette"
            title: root.words.look_more_title
            subtitle: root.words.look_more_text
            DButton {
                variant: "tonal"
                text: root.words.open
                onClicked: PopoutService.openSettingsWithTab("theme")
            }
        }
    }

    SettingsCard {
        title: root.words.setup_title
        visible: root.known

        Extra {
            visible: root.info.nvidia === true
            words: root.words
            iconName: "memory"
            title: root.words.nvidia_title
            subtitle: root.words.nvidia_text
            done: root.info.nvidia_done === true
            command: ["pkexec", "/usr/bin/duxova", "--yes", "nvidia"]
            doneText: root.words.restart_note
            onFinished: {
                const code = output.match(/^code: (\d+)$/m);
                if (code)
                    message = root.words.nvidia_code.arg(code[1]);
            }
        }

        Extra {
            words: root.words
            iconName: "backup"
            title: root.words.backup_title
            subtitle: root.words.backup_text
            done: root.info.backup_done === true
            command: ["flatpak", "install", "--noninteractive", "-y", "flathub", "org.gnome.World.PikaBackup"]
            openCommand: ["flatpak", "run", "org.gnome.World.PikaBackup"]
        }

        Extra {
            words: root.words
            iconName: "match_case"
            title: root.words.fonts_title
            subtitle: root.words.fonts_text
            done: root.info.fonts_done === true
            buttonText: root.words.accept
            command: ["pkexec", "/usr/bin/duxova", "--yes", "ms-fonts"]

            body: DButton {
                visible: root.info.fonts_done !== true
                variant: "text"
                text: root.words.license
                onClicked: Qt.openUrlExternally("https://corefonts.sourceforge.net/eula.htm")
            }
        }

        Extra {
            id: tpm
            visible: root.info.encrypted === true && root.info.tpm === true
            words: root.words
            iconName: "lock_open"
            title: root.words.tpm_title
            subtitle: root.info.secure_boot === false && !done ? root.words.tpm_secure_boot : root.words.tpm_text
            done: root.info.tpm_done === true
            ready: root.info.secure_boot === true && passphrase.text !== ""
            buttonText: root.words.enable
            input: passphrase.text
            command: ["pkexec", "/usr/bin/duxova", "tpm", "on"]
            doneText: root.words.restart_note
            onFinished: passphrase.text = ""

            body: DTextField {
                id: passphrase
                visible: !tpm.done && root.info.secure_boot === true
                height: visible ? implicitHeight : 0
                width: parent.width
                placeholderText: root.words.passphrase
                echoMode: TextInput.Password
                showPasswordToggle: true
                leftIconName: "key"
                onAccepted: tpm.run()
            }
        }

        Extra {
            visible: root.info.gaming === true
            words: root.words
            iconName: "sports_esports"
            title: root.words.gaming_title
            subtitle: root.words.gaming_text
            done: root.info.gaming_done === true
            command: ["pkexec", "/usr/bin/duxova", "--yes", "gaming"]
            openCommand: ["sh", "-c", "exec setsid -f steam > /dev/null 2>&1"]
        }

        Extra {
            words: root.words
            iconName: "language"
            title: root.words.input_title
            subtitle: root.words.input_text
            done: (root.info.input ?? []).length > 0
            ready: root.languages.length > 0
            command: ["pkexec", "/usr/bin/duxova", "--yes", "input", ...root.languages]
            doneText: root.words.relogin_note

            body: Row {
                spacing: Theme.spacingS
                visible: (root.info.input ?? []).length === 0
                Repeater {
                    model: [["zh", "中文"], ["ja", "日本語"], ["ko", "한국어"]]
                    DButton {
                        required property var modelData
                        readonly property bool chosen: root.languages.includes(modelData[0])
                        variant: chosen ? "filled" : "outlined"
                        iconName: chosen ? "check" : ""
                        text: modelData[1]
                        onClicked: root.languages = chosen ? root.languages.filter(l => l !== modelData[0]) : [...root.languages, modelData[0]]
                    }
                }
            }
        }

        SettingsRow {
            iconName: "history"
            title: root.words.snapshots_title
            subtitle: root.words.snapshots_text
            DButton {
                variant: "tonal"
                text: root.words.open
                onClicked: root.snapshotsRequested()
            }
        }
    }

    Item {
        width: parent.width
        height: Theme.buttonHeightM + Theme.spacingL * 2
        DButton {
            anchors.centerIn: parent
            buttonHeight: Theme.buttonHeightM
            iconName: "check"
            text: root.words.close
            onClicked: root.closed()
        }
    }
}
