import QtQuick
import calamares.slideshow 1.0
import "strings.js" as Strings

Presentation {
    id: show
    readonly property var slides: Strings.slides[Qt.locale().name.split("_")[0]] || Strings.slides.en
    property int index: 0

    Timer { interval: 7000; running: show.activatedInCalamares; repeat: true; onTriggered: show.index = (show.index + 1) % show.slides.length }

    Rectangle {
        anchors.fill: parent
        color: "#141218"
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.8
            spacing: 18
            Image { source: "logo.png"; width: 120; height: 120; fillMode: Image.PreserveAspectFit; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: show.slides[show.index][0]; color: "#E6E0E9"; font.family: "Google Sans Flex"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: show.slides[show.index][1]; color: "#CAC4D0"; font.family: "Google Sans Flex"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
        }
    }
}
