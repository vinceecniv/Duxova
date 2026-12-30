// Material 3 buttons: text (cancel), tonal (back) and filled (next).
import io.calamares.ui 1.0
import io.calamares.core 1.0
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: navigationBar
    color: "#141218"
    height: 72

    component Pill: Rectangle {
        id: pill
        property string label
        property color fill: "transparent"
        property color ink: "#D0BCFF"
        signal clicked
        implicitWidth: text.implicitWidth + 48
        implicitHeight: 40
        radius: 20
        color: enabled ? fill : fill.a > 0 ? "#2B2930" : "transparent"
        activeFocusOnTab: enabled
        border { width: activeFocus ? 2 : 0; color: "#EADDFF" }
        // Alt with the marked letter of the label, as on ordinary buttons.
        Shortcut {
            readonly property var letter: pill.label.match(/&([^&])/)
            sequence: letter ? "Alt+" + letter[1].toUpperCase() : ""
            enabled: pill.enabled && pill.visible
            onActivated: pill.clicked()
        }
        Keys.onReturnPressed: clicked()
        Keys.onSpacePressed: clicked()
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: pill.ink
            opacity: !pill.enabled ? 0 : mouse.pressed ? 0.12 : mouse.containsMouse ? 0.08 : 0
        }
        Text {
            id: text
            anchors.centerIn: parent
            text: pill.label.replace(/&/g, "")
            font { family: "Google Sans Flex"; pixelSize: 14; weight: Font.DemiBold }
            color: pill.enabled ? pill.ink : "#79747E"
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 8
        Pill {
            label: ViewManager.quitLabel
            enabled: ViewManager.quitEnabled
            visible: ViewManager.quitVisible
            onClicked: ViewManager.quit()
        }
        Item { Layout.fillWidth: true }
        Pill {
            label: ViewManager.backLabel
            fill: "#4A4458"; ink: "#E8DEF8"
            enabled: ViewManager.backEnabled
            visible: ViewManager.backAndNextVisible
            onClicked: ViewManager.back()
        }
        Pill {
            label: ViewManager.nextLabel
            fill: "#D0BCFF"; ink: "#381E72"
            enabled: ViewManager.nextEnabled
            visible: ViewManager.backAndNextVisible
            onClicked: ViewManager.next()
        }
    }
}
