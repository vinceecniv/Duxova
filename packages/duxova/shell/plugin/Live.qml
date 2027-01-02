import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.DCommon.Widgets
import qs.Services
import qs.Widgets
import "Words.js" as Words

// On the background of the live session: the way back to the installer, and to turning the computer off.
Scope {
    id: root

    readonly property var words: Words.forLocale(Qt.locale().name)
    readonly property var installer: ToplevelManager.toplevels.values.find(window => window.appId === "io.calamares.calamares") ?? null

    function install() {
        if (installer)
            installer.activate();
        else
            Quickshell.execDetached(["/usr/libexec/duxova/start-installer"]);  // does nothing while one is starting
    }

    // A screen that is added later.
    Connections {
        target: Quickshell
        function onScreensChanged() {
            Quickshell.execDetached(["/usr/libexec/duxova/scale-screens"]);
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            WlrLayershell.layer: WlrLayer.Bottom  // behind the windows
            WlrLayershell.namespace: "duxova-live"
            exclusiveZone: 0
            color: "transparent"
            implicitWidth: 460
            implicitHeight: content.implicitHeight + 2 * Theme.spacingXL

            Rectangle {
                anchors.fill: parent
                radius: Theme.cornerRadius * 2
                color: Theme.surfaceContainer
            }

            Column {
                id: content
                anchors.centerIn: parent
                width: parent.width - 2 * Theme.spacingXL
                spacing: Theme.spacingM

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Quickshell.iconPath("duxova-logo")
                    sourceSize: Qt.size(128, 128)
                    width: 64
                    height: 64
                }

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.words.live_title
                    font.pixelSize: Theme.fontSizeXLarge
                    font.weight: Font.Medium
                }

                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.words.live_text
                    color: Theme.surfaceVariantText
                }

                DButton {
                    width: parent.width
                    iconName: "install_desktop"
                    text: root.words.live_install
                    onClicked: root.install()
                }

                DButton {
                    width: parent.width
                    variant: "tonal"
                    iconName: "power_settings_new"
                    text: root.words.live_power
                    onClicked: PopoutService.openPowerMenu()
                }
            }
        }
    }
}
