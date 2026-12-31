import QtQuick
import Quickshell.Io
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// The Duxova card on Settings > About. duxova-shell-dir puts it there.
SettingsCard {
    id: root

    property string version: ""
    property string kernel: ""
    readonly property string website: "https://github.com/vinceecniv/Duxova"
    readonly property var compositors: ({
            isNiri: "Niri", isHyprland: "Hyprland", isMango: "MangoWC", isSway: "Sway", isLabwc: "labwc", isScroll: "Scroll",
            isMiracle: "Miracle WM", isUmbriel: "Umbriel"
        })
    readonly property string compositor: compositors[Object.keys(compositors).find(key => CompositorService[key])] ?? ""
    readonly property var words: @WORDS@
    readonly property var text: words[Qt.locale().name.split("_")[0]] ?? words.en

    FileView {
        path: "/etc/os-release"
        onLoaded: root.version = (text().match(/^VERSION_ID="?([^"\n]+)/m) ?? ["", ""])[1]
    }

    FileView {
        path: "/proc/sys/kernel/osrelease"
        onLoaded: root.kernel = text().trim()
    }

    SettingsRow {
        body: Column {
            width: parent.width
            spacing: Theme.spacingM

            Item {
                width: parent.width
                height: wordmark.height

                Wordmark {
                    id: wordmark
                }

                StyledText {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: root.version + " beta"
                    font.pixelSize: Theme.fontSizeXLarge
                    color: Theme.surfaceVariantText
                }
            }

            StyledText {
                width: parent.width
                text: root.text.intro
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }
        }
    }

    SettingsRow {
        title: root.text.base
        subtitle: "Fedora " + root.version + (root.kernel ? " · Linux " + root.kernel : "")
    }

    SettingsRow {
        visible: root.compositor !== ""
        title: root.text.wm
        subtitle: root.compositor
    }

    SettingsLinkRow {
        iconName: "code"
        title: root.text.website
        subtitle: root.website.replace("https://", "")
        url: root.website
    }
}
