import QtQuick
import qs.DCommon.Widgets

// A field for a password.
DTextField {
    width: parent.width
    echoMode: TextInput.Password
    showPasswordToggle: true
    hidePlaceholderOnFocus: false
}
