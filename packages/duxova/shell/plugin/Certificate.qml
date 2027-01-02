import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

// The invitation to the certificate, in the first tour. It looks like the certificate itself (repository duxova-website,
// certificate/draw.js), with its colors and not those of the theme: it is a ticket, not a setting.
ClippingRectangle {
    id: root

    required property var words
    property real time: 0  // in seconds
    readonly property string bodyPath: "M68 28H126C182 28 228 72 228 128S182 228 126 228H68A40 40 0 0 1 28 188V68A40 40 0 0 1 68 28Z"
    readonly property string starPath: "M118.54 71.27A8 8 0 0 1 133.46 71.27L144.66 100.20A16 16 0 0 0 153.80 109.34L182.73 120.54A8 8 0 0 1 182.73 135.46L153.80 146.66A16 16 0 0 0 144.66 155.80L133.46 184.73A8 8 0 0 1 118.54 184.73L107.34 155.80A16 16 0 0 0 98.20 146.66L69.27 135.46A8 8 0 0 1 69.27 120.54L98.20 109.34A16 16 0 0 0 107.34 100.20Z"
    signal opened

    height: Math.max(176, label.height + 2 * Theme.spacingXL)
    radius: Theme.cornerRadiusXL ?? 28
    color: "#2a1458"

    // Ten times a second is enough for something this slow, and only in the window that is in use.
    Timer {
        interval: 100
        repeat: true
        running: root.visible && root.Window.active && !Theme.reduceMotion
        onTriggered: root.time += interval / 1000
    }

    component Drawing: Shape {
        id: drawing
        property string path
        property color ink
        property real size: 1  // of the 256 wide drawing
        width: 256
        height: 256
        scale: size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: drawing.ink
            PathSvg {
                path: drawing.path
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#2a1458" }
            GradientStop { position: 1; color: "#4f378b" }
        }
    }

    DMaterialShape {
        width: 300
        height: width
        x: root.width - 232
        y: -96
        respectThemeShape: false
        shape: "cookie12"
        color: "#5d4599"
        rotation: 12
    }

    Repeater {
        // x from the right, y as a part of the height, size, turn
        model: [[262, 0.16, 0.10, 20], [214, 0.72, 0.14, 55], [150, 0.9, 0.08, 10], [24, 0.2, 0.13, 70], [30, 0.62, 0.09, 30], [84, 0.84, 0.16, 15], [300, 0.5, 0.07, 45], [188, 0.12, 0.08, 62], [340, 0.84, 0.09, 5]]
        Drawing {
            required property var modelData
            required property int index
            x: root.width - modelData[0] - 128
            y: root.height * modelData[1] - 128
            size: modelData[2]
            rotation: modelData[3]
            path: root.starPath
            ink: index % 4 === 1 ? "#ffb1c8" : "#eaddff"
            opacity: 0.6 + 0.35 * Math.sin(root.time * (0.9 + index * 0.17) + index * 2)
        }
    }

    Item {
        id: rocket
        // The middle of the D
        x: root.width - 104 + 2 * Math.sin(root.time * 0.9)
        y: root.height * 0.42 + 3 * Math.sin(root.time * 1.3)
        rotation: -45

        Repeater {
            model: 14
            Rectangle {
                required property int index
                readonly property real life: (index + 0.5) / 14
                width: 2 * (8 + 20 * life)
                height: width
                radius: width / 2
                x: -78 - 92 * life - width / 2
                y: 11 * life * Math.sin(index * 2.4) - height / 2
                color: "#9a86cf"
                opacity: 0.8 * (1 - life)
            }
        }
        Repeater {
            model: [[-25, 18, "#b69df8"], [0, 38, "#ffb1c8"], [25, 18, "#b69df8"]]
            Rectangle {
                required property var modelData
                width: modelData[1]
                height: 12
                radius: 6
                x: -51 - width
                y: modelData[0] - 6
                color: modelData[2]
            }
        }
        Drawing {
            x: -128
            y: -128
            size: 0.42
            path: root.bodyPath
            ink: "#eaddff"
        }
        Drawing {
            x: -128
            y: -128
            size: 0.42
            path: root.starPath
            ink: "#4f378b"
        }
    }

    Column {
        id: label
        x: Theme.spacingXL
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - 250 - Theme.spacingXL
        spacing: Theme.spacingS

        StyledText {
            width: parent.width
            text: root.words.certificate_title
            font.pixelSize: Theme.fontSizeXLarge + 2
            font.weight: Theme.fontWeightBold
            color: "#ffffff"
            wrapMode: Text.WordWrap
        }
        StyledText {
            width: parent.width
            text: root.words.certificate_text
            font.pixelSize: Theme.fontSizeMedium
            color: "#dccbfa"
            wrapMode: Text.WordWrap
        }
        Item {
            width: 1
            height: Theme.spacingXS
        }
        DButton {
            iconName: "workspace_premium"
            text: root.words.certificate_button
            backgroundColor: "#ffb1c8"
            textColor: "#492532"
            focusRingColor: "#ffffff"
            onClicked: root.opened()
        }
    }
}
