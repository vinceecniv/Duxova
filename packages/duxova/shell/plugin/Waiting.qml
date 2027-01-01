import QtQuick
import qs.Common
import qs.Widgets

// A text that ends in "…", with a wave through the three dots. Only how transparent they are changes, so nothing moves.
StyledText {
    id: root

    property string words: ""
    property bool waiting: true
    readonly property bool moving: waiting && visible && !Theme.reduceMotion
    property real phase: 0

    function dot(index) {
        const wave = (1 + Math.cos(2 * Math.PI * (phase - index * 0.2))) / 2;
        const alpha = color.a * (0.2 + 0.8 * Math.round(wave * 16) / 16);  // in steps: a new text only when it looks different
        return '<font color="' + Qt.rgba(color.r, color.g, color.b, Math.min(alpha, 0.99)) + '">.</font>';
    }

    textFormat: moving ? Text.StyledText : Text.PlainText
    text: moving ? words.replace(/…$/, "") + [0, 1, 2].map(dot).join("") : words
    Accessible.name: words

    NumberAnimation on phase {
        running: root.moving
        from: 0
        to: 1
        duration: 1400
        loops: Animation.Infinite
    }
}
