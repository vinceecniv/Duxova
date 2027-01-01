import QtQuick
import qs.Common
import qs.DCommon.Widgets

// The shapes behind the logo: those of Dux Shell's DShapeHero, but they turn and float, so slowly that you hardly see it.
// Only in the window that is in use, as every frame costs some power.
Item {
    id: root

    required property var hero
    readonly property real drift: 7
    property real time: 0  // once around in six minutes; every movement fits in it a whole number of times

    function wave(times, start) {
        return Math.sin(2 * Math.PI * (time * times + start));
    }

    // No animation: that draws at the full rate of the screen, and for this 20 times a second looks the same.
    Timer {
        interval: 50
        repeat: true
        running: root.visible && root.Window.active && !Theme.reduceMotion
        onTriggered: root.time = (root.time + interval / 360000) % 1
    }

    component Decoration: DMaterialShape {
        height: width
        respectThemeShape: false
    }

    Decoration {
        width: root.hero.backdropSize * 1.15
        x: parent.width - width * 0.62 + root.wave(9, 0) * root.drift
        y: -height * 0.42 + root.wave(7, 0.25) * root.drift
        shape: "cookie12"
        color: root.hero.tints[0]
        rotation: 12 + root.time * 360
    }

    Decoration {
        width: root.hero.backdropSize * 0.8
        x: -width * 0.38 + root.wave(8, 0.4) * root.drift
        y: parent.height - height * 0.58 + root.wave(10, 0) * root.drift
        shape: "softBurst"
        color: root.hero.tints[1]
        rotation: -8 - root.time * 360
    }

    Decoration {
        width: root.hero.accentSize * 0.6
        x: parent.width * 0.12 + root.wave(11, 0.1) * root.drift
        y: root.hero.paddingV * 0.6 + root.wave(13, 0.6) * root.drift
        shape: "flower"
        color: root.hero.tints[3]
        rotation: root.time * 720
    }

    Decoration {
        width: root.hero.accentSize * 0.75
        x: parent.width * 0.8 + root.wave(10, 0.7) * root.drift
        y: parent.height - height - root.hero.paddingV * 0.5 + root.wave(12, 0.3) * root.drift
        shape: "pill"
        color: root.hero.tints[2]
        rotation: -40 + root.wave(6, 0) * 15
    }
}
