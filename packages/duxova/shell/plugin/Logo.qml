import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Common
import qs.DCommon.Widgets

// The picture in front of a component: the logo that Dux Shell has for its launcher button, or the icon of the app.
Item {
    id: root

    required property string component
    property real indent: 0
    readonly property var assets: ({shell: "duxlogo.svg", mango: "mango.png", labwc: "labwc.png", scroll: "sway.svg", miracle: "miraclewm.svg"})
    readonly property var symbols: ({apps: "apps", greeter: "login"})

    width: 32 + indent
    height: 32

    Image {
        visible: !(root.component in root.symbols)
        anchors.right: parent.right
        width: 32
        height: 32
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        source: !visible ? "" : ["files", "calendar", "edit", "music"].includes(root.component) ? Quickshell.iconPath("dev.duxlabs." + root.component)
            : "file://" + Theme.shellDir + "/assets/" + (root.assets[root.component] ?? root.component + ".svg")
        // The logo of Dux Shell is plain white: it needs the color of the theme to show on a light card.
        layer.enabled: root.component === "shell"
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: Theme.primary
        }
    }

    DIcon {
        visible: root.component in root.symbols
        x: root.indent + (32 - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        name: root.symbols[root.component] ?? ""
        size: Theme.iconSize
        color: Theme.primary
    }
}
