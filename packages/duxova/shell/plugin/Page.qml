import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// A window like Dux Shell's own settings: a list of pages on the left, and the chosen one in cards next to it. Text
// belongs in a card; only titles are on the background. In a narrow window the list becomes a row of icons. Guided: one
// page after another, with a footer. A window with one page has only the header.
DFloatingWindow {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing
    property bool busy: false
    // The standard theme of Dux Shell has no error color for light mode and falls back on the pale one for dark mode.
    readonly property color errorColor: Theme.isLightMode && Theme.error.hslLightness > 0.6 ? "#b3261e" : Theme.error
    property var tabs: []  // {text, icon, hint, accent, hidden} of each step
    property int step: 0
    property string sub: ""       // a page below the current one
    property string subTitle: ""
    property bool guided: false
    readonly property var shown: tabs.map((tab, index) => index).filter(index => !tabs[index].hidden)
    readonly property int place: shown.indexOf(step)
    readonly property bool listed: tabs.length > 0 && !guided && width >= SettingsMetrics.sidebarWidth + 480
    readonly property bool headed: tabs.length > 0 && !guided || sub !== ""
    property int preferredWidth: tabs.length > 0 && !guided ? SettingsMetrics.windowWidth : 720
    property int preferredHeight: 760

    function go(index) {
        sub = "";
        step = index;
    }

    implicitWidth: widthWithin(preferredWidth, 80)
    implicitHeight: heightWithin(preferredHeight, 80)
    minimumSize: Qt.size(Math.min(520, implicitWidth), Math.min(420, implicitHeight))
    visible: false
    onClosed: visible = false
    onStepChanged: flickable.contentY = 0
    onSubChanged: flickable.contentY = 0

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.sub !== "" ? root.sub = "" : root.closed()

        DWindowDragArea {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: SettingsMetrics.pageHeaderHeight
            visible: root.listed
            controls: windowControls
        }

        // As high as the title of the page, so that the list starts next to the first card.
        Item {
            id: brand
            width: list.width
            height: SettingsMetrics.pageHeaderHeight
            visible: root.listed

            Wordmark {
                x: SettingsMetrics.paneMargin + Theme.spacingL
                anchors.verticalCenter: parent.verticalCenter
                height: 36
                ink: Theme.surfaceText
            }
        }

        DFlickable {
            id: list
            anchors { left: parent.left; top: brand.bottom; bottom: parent.bottom }
            width: root.listed ? SettingsMetrics.sidebarWidth : 0
            visible: root.listed
            clip: true
            contentWidth: width
            contentHeight: pages.height

            Column {
                id: pages
                x: SettingsMetrics.paneMargin
                width: list.width - x * 2
                bottomPadding: SettingsMetrics.paneMargin
                spacing: SettingsMetrics.groupGap

                Repeater {
                    model: root.listed ? root.shown : []
                    SettingsSidebarItem {
                        required property int modelData
                        required property int index
                        readonly property var tab: root.tabs[modelData]
                        iconName: tab.icon
                        title: tab.text
                        hint: tab.hint ?? ""
                        accent: tab.accent ?? ""
                        active: root.step === modelData
                        isFirstInGroup: index === 0
                        isLastInGroup: index === root.shown.length - 1
                        onClicked: root.go(modelData)
                    }
                }
            }
        }

        DWindowHeader {
            id: header
            anchors { right: parent.right; top: parent.top }
            width: root.listed ? implicitWidth : parent.width
            height: root.listed ? SettingsMetrics.pageHeaderHeight : implicitHeight
            buttonsOnly: root.listed
            controls: windowControls
            title: root.title
            onCloseRequested: root.closed()
        }

        DTabBar {
            id: tabBar
            anchors { horizontalCenter: parent.horizontalCenter; top: header.bottom }
            width: column.width
            visible: root.tabs.length > 0 && !root.guided && !root.listed
            height: visible ? implicitHeight : 0
            spacing: Theme.spacingXS
            // Only the icons: the names of the pages do not fit next to each other. The name of this one is under it.
            model: root.shown.map(index => ({icon: root.tabs[index].icon}))
            currentIndex: root.place
            onTabClicked: index => root.go(root.shown[index])
        }

        Item {
            id: pane
            anchors { left: list.right; right: parent.right; top: root.listed ? parent.top : tabBar.bottom; bottom: footer.top }

            Row {
                id: heading
                x: column.x
                width: column.width - (root.listed ? header.width : 0)
                height: root.headed ? SettingsMetrics.pageHeaderHeight : 0
                visible: root.headed
                spacing: Theme.spacingS

                DActionButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.sub !== ""
                    buttonSize: Theme.iconButtonSize
                    iconName: "arrow_back"
                    iconSize: Theme.iconSizeMedium
                    iconColor: Theme.surfaceText
                    Accessible.name: I18n.tr("Back", "greeter back button")
                    onClicked: root.sub = ""
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x
                    text: root.sub !== "" ? root.subTitle : root.tabs[root.step]?.text ?? ""
                    font.pixelSize: Theme.fontSizeXLarge
                    font.weight: Theme.fontWeightMedium
                    color: Theme.surfaceText
                    elide: Text.ElideRight
                }
            }

            DFlickable {
                id: flickable
                anchors { left: parent.left; right: parent.right; top: heading.bottom; bottom: parent.bottom }
                clip: true
                contentWidth: width
                contentHeight: column.height + Theme.spacingXL

                Column {
                    id: column
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(720, parent.width - Theme.spacingXL * 2)
                    spacing: SettingsMetrics.cardGap
                }
            }
        }

        Item {
            id: footer
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: column.width
            visible: root.guided && root.sub === ""
            height: visible ? Theme.buttonHeightM + Theme.spacingL * 2 : 0

            DButton {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                visible: root.place > 0
                variant: "tonal"
                buttonHeight: Theme.buttonHeightM
                iconName: "arrow_back"
                text: I18n.tr("Back", "greeter back button")
                onClicked: root.go(root.shown[root.place - 1])
            }

            Row {
                anchors.centerIn: parent
                spacing: Theme.spacingS
                Repeater {
                    model: root.shown.length
                    Rectangle {
                        required property int index
                        width: index === root.place ? Theme.spacingXL : Theme.spacingS
                        height: Theme.spacingS
                        radius: height / 2
                        color: index === root.place ? Theme.primary : Theme.outline
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.shortDuration
                            }
                        }
                    }
                }
            }

            DButton {
                readonly property bool last: root.place === root.shown.length - 1
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                buttonHeight: Theme.buttonHeightM
                iconName: last ? "check" : "arrow_forward"
                text: last ? I18n.tr("Finish", "greeter finish button") : I18n.tr("Next", "greeter next button")
                onClicked: last ? root.closed() : root.go(root.shown[root.place + 1])
            }
        }
    }

    FloatingWindowControls {
        id: windowControls
        targetWindow: root
    }
}
