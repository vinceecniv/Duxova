import QtQuick
import QtQuick.Effects
import qs.Common

// The logo with the name, in the colors of the theme. Also on Settings > About.
Item {
    id: root

    property color ink: Theme.surfaceText

    height: 64
    width: height * 823 / 224  // the size of the drawing; see branding/logo.py

    component Part: Image {
        height: root.height
        sourceSize.height: height * 2
        mipmap: true  // smooth edges, also at a fractional scale
        layer.enabled: true
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: Theme.primary
        }
    }

    Part {
        source: "file:///usr/share/duxova/logo/duxova-logo-white.svg"
        width: height
    }

    Part {
        source: "file:///usr/share/duxova/logo/duxova-name-white.svg"
        width: root.width
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: root.ink
        }
    }
}
