import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: show
    readonly property bool dutch: Qt.locale().name.startsWith("nl")
    readonly property var slides: dutch ? [
        ["Welkom bij Duxova", "Dux Shell op een schone Fedora-basis."],
        ["Super + spatie", "Opent de launcher: apps, bestanden, rekenen en meer."],
        ["Een update die tegenvalt?", "Kies Snapshots in het bootmenu en ga terug naar hoe het was."],
        ["Een andere window manager?", "duxova wm add sway, en kies hem bij het inloggen."],
        ["Stable of git", "duxova channel laat zien wat je volgt en wisselt per onderdeel."]
    ] : [
        ["Welcome to Duxova", "Dux Shell on a clean Fedora base."],
        ["Super + space", "Opens the launcher: apps, files, sums and more."],
        ["An update that went wrong?", "Choose Snapshots in the boot menu and go back to how it was."],
        ["Another window manager?", "duxova wm add sway, then choose it when you log in."],
        ["Stable or git", "duxova channel shows what you follow and switches per component."]
    ]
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
            Text { text: show.slides[show.index][0]; color: "#E6E0E9"; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.DemiBold; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
            Text { text: show.slides[show.index][1]; color: "#CAC4D0"; font.family: "Inter"; font.pixelSize: 17; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
        }
    }
}
