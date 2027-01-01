import QtQuick
import qs.DCommon.Widgets
import qs.Services
import "Words.js" as Words

// Restarts into the settings of the firmware, where Secure Boot and the security chip are turned on.
DButton {
    readonly property bool possible: SessionService.firmwareSetupSupported

    visible: possible
    variant: "tonal"
    text: Words.forLocale(Qt.locale().name).firmware_open
    onClicked: SessionService.rebootToFirmwareSetup()
}
