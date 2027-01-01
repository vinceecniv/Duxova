import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Settings.Widgets
import qs.Widgets

// Makes a report for an issue on GitHub. The user sees and can change it before it goes anywhere.
SettingsRow {
    id: root

    required property var words
    required property color errorColor
    property bool shown: false
    property bool copied: false
    property string problem: ""

    iconName: "bug_report"
    title: words.report_title
    subtitle: words.report_text

    function share() {
        Quickshell.execDetached(["wl-copy", "--type", "text/plain;charset=utf-8", "--", report.text]);
        copied = true;
        Qt.openUrlExternally("https://github.com/vinceecniv/Duxova/issues");
    }

    Runner {
        id: runner
        onSucceeded: {
            report.text = output.trim();
            root.shown = true;
        }
        onFailed: message => root.problem = root.words.failed.arg(message)
    }

    DButton {
        variant: "tonal"
        enabled: !runner.running
        text: root.shown ? root.words.cancel : root.words.open
        onClicked: {
            root.copied = false;
            root.problem = "";
            if (root.shown)
                root.shown = false;
            else
                runner.start(["duxova", "report"]);
        }
    }

    body: Column {
        width: parent.width
        spacing: Theme.spacingM
        visible: root.shown || root.problem !== ""

        StyledText {
            width: parent.width
            visible: root.problem !== ""
            text: root.problem
            color: root.errorColor
            wrapMode: Text.Wrap
        }

        StyledText {
            width: parent.width
            visible: root.shown
            text: root.words.report_note
            color: Theme.surfaceVariantText
            wrapMode: Text.Wrap
        }

        StyledRect {
            width: parent.width
            height: 260
            visible: root.shown
            radius: Theme.cornerRadius
            color: Theme.surfaceContainerHighest

            DFlickable {
                id: view
                anchors.fill: parent
                anchors.margins: Theme.spacingM
                clip: true
                contentWidth: width
                contentHeight: report.implicitHeight

                TextEdit {
                    id: report
                    width: view.width
                    color: Theme.surfaceText
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimary
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.WrapAnywhere
                    selectByMouse: true
                    Accessible.name: root.words.report_title
                    onCursorRectangleChanged: {
                        if (!activeFocus)
                            return;
                        if (cursorRectangle.y < view.contentY)
                            view.contentY = cursorRectangle.y;
                        else if (cursorRectangle.y + cursorRectangle.height > view.contentY + view.height)
                            view.contentY = cursorRectangle.y + cursorRectangle.height - view.height;
                    }
                }
            }
        }

        DButton {
            visible: root.shown
            iconName: "content_copy"
            text: root.words.report_button
            onClicked: root.share()
        }

        StyledText {
            width: parent.width
            visible: root.shown && root.copied
            text: root.words.report_copied
            color: Theme.primary
            wrapMode: Text.Wrap
        }
    }
}
