// Material 3 navigation drawer: icon and label, a pill for the current step.
import io.calamares.ui 1.0
import io.calamares.core 1.0
import QtQuick
import QtQuick.Layouts
import "strings.js" as Strings
import "liftoff.js" as Liftoff

Rectangle {
    id: sideBar
    anchors.fill: parent
    color: "#1D1B20"

    // In the order of settings.conf.
    readonly property var icons: ["waving_hand", "location_on", "keyboard", "space_dashboard", "hard_drive", "person", "checklist", "download", "task_alt"]

    FontLoader { id: symbols; source: "file:///usr/share/calamares/branding/duxova/symbols.ttf" }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 4

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.bottomMargin: 20
            Layout.preferredWidth: 88
            Layout.preferredHeight: 88
            source: "file:/" + Branding.imagePath(Branding.ProductLogo)
            sourceSize: Qt.size(176, 176)
        }

        Repeater {
            model: ViewManager
            Rectangle {
                readonly property bool current: index === ViewManager.currentStepIndex
                readonly property bool done: index < ViewManager.currentStepIndex
                readonly property bool filled: !!Liftoff.steps && Liftoff.steps.includes(index)
                readonly property color ink: current ? "#EADDFF" : done ? "#D0BCFF" : "#CAC4D0"
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 22
                color: current ? "#4F378B" : "transparent"
                Behavior on color { ColorAnimation { duration: 200 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 10
                    Text {
                        Layout.preferredWidth: 22
                        text: parent.parent.filled ? "" : parent.parent.done ? "check" : (sideBar.icons[index] ?? "circle")
                        font { family: symbols.name; pixelSize: 22 }
                        color: parent.parent.ink
                        Image { anchors.centerIn: parent; visible: parent.parent.parent.filled; source: "liftoff-step.svg"; sourceSize: Qt.size(22, 22) }
                    }
                    Text {
                        Layout.fillWidth: true
                        // The model does not announce a change of language; the button labels do.
                        text: (ViewManager.nextLabel, ViewManager.data(ViewManager.index(index, 0), Qt.DisplayRole))
                        elide: Text.ElideRight
                        font { family: "Google Sans Flex"; pixelSize: 14; weight: parent.parent.current ? Font.DemiBold : Font.Medium }
                        color: parent.parent.ink
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // The answers came from Duxova Liftoff.
        Rectangle {
            visible: !!Liftoff.steps
            Layout.fillWidth: true
            Layout.preferredHeight: card.implicitHeight + 24
            radius: 20
            color: "#2B2930"
            RowLayout {
                id: card
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                spacing: 10
                Image { source: "liftoff.svg"; sourceSize: Qt.size(80, 80); Layout.preferredWidth: 40; Layout.preferredHeight: 40; Layout.alignment: Qt.AlignTop }
                ColumnLayout {
                    spacing: 2
                    Text { Layout.fillWidth: true; text: "Liftoff"; font { family: "Google Sans Flex"; pixelSize: 14; weight: Font.DemiBold } color: "#EADDFF" }
                    Text { Layout.fillWidth: true; text: (ViewManager.nextLabel, Strings.liftoff[Qt.locale().name.split("_")[0]] || Strings.liftoff.en)[0]; wrapMode: Text.WordWrap; font { family: "Google Sans Flex"; pixelSize: 12 } color: "#CAC4D0" }
                }
            }
        }
    }
}
