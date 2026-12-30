import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

// A window with the header of Dux Shell and a scrolling column.
DFloatingWindow {
    id: root

    default property alias page: column.data
    property alias spacing: column.spacing
    property int preferredWidth: 720
    property int preferredHeight: 760

    implicitWidth: widthWithin(preferredWidth, 80)
    implicitHeight: heightWithin(preferredHeight, 80)
    minimumSize: Qt.size(Math.min(520, implicitWidth), Math.min(420, implicitHeight))
    visible: false

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.closed()

        DWindowHeader {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top }
            controls: windowControls
            title: root.title
            onCloseRequested: root.closed()
        }

        DFlickable {
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom }
            clip: true
            contentWidth: width
            contentHeight: column.height + Theme.spacingXL

            Column {
                id: column
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(640, parent.width - Theme.spacingXL * 2)
                spacing: Theme.spacingS
            }
        }
    }

    FloatingWindowControls {
        id: windowControls
        targetWindow: root
    }
}
