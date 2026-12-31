import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets

// A window with the header of Dux Shell and a scrolling column. More than one step: guided with a footer to go through
// them, otherwise with tabs to go straight to one.
DFloatingWindow {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing
    property bool busy: false
    property int steps: 1
    property int step: 0
    property var tabs: []  // {text, icon} of each step
    property bool guided: false
    property int preferredWidth: 720
    property int preferredHeight: 760

    implicitWidth: widthWithin(preferredWidth, 80)
    implicitHeight: heightWithin(preferredHeight, 80)
    minimumSize: Qt.size(Math.min(520, implicitWidth), Math.min(420, implicitHeight))
    visible: false
    onClosed: visible = false
    onStepChanged: flickable.contentY = 0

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

        DTabBar {
            id: tabBar
            anchors { horizontalCenter: parent.horizontalCenter; top: header.bottom }
            width: column.width
            visible: root.steps > 1 && !root.guided
            height: visible ? implicitHeight : 0
            spacing: Theme.spacingXS
            model: root.tabs
            currentIndex: root.step
            onTabClicked: index => root.step = index
        }

        DFlickable {
            id: flickable
            anchors { left: parent.left; right: parent.right; top: tabBar.bottom; topMargin: tabBar.visible ? Theme.spacingL : 0; bottom: footer.top }
            clip: true
            contentWidth: width
            contentHeight: column.height + Theme.spacingXL

            Column {
                id: column
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(640, parent.width - Theme.spacingXL * 2)
                spacing: Theme.spacingXL
            }
        }

        Item {
            id: footer
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: column.width
            visible: root.steps > 1 && root.guided
            height: visible ? Theme.buttonHeightM + Theme.spacingL * 2 : 0

            DButton {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                visible: root.step > 0
                variant: "tonal"
                buttonHeight: Theme.buttonHeightM
                iconName: "arrow_back"
                text: I18n.tr("Back", "greeter back button")
                onClicked: root.step--
            }

            Row {
                anchors.centerIn: parent
                spacing: Theme.spacingS
                Repeater {
                    model: root.steps
                    Rectangle {
                        required property int index
                        width: index === root.step ? Theme.spacingXL : Theme.spacingS
                        height: Theme.spacingS
                        radius: height / 2
                        color: index === root.step ? Theme.primary : Theme.outline
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.shortDuration
                            }
                        }
                    }
                }
            }

            DButton {
                readonly property bool last: root.step === root.steps - 1
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                buttonHeight: Theme.buttonHeightM
                iconName: last ? "check" : "arrow_forward"
                text: last ? I18n.tr("Finish", "greeter finish button") : I18n.tr("Next", "greeter next button")
                onClicked: last ? root.closed() : root.step++
            }
        }
    }

    FloatingWindowControls {
        id: windowControls
        targetWindow: root
    }
}
