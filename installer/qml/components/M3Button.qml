import QtQuick
import QtQuick.Controls
import "../theme"

Button {
    id: control
    property bool filled: true
    property bool tonal: false

    implicitHeight: 46
    implicitWidth: Math.max(116, labelText.implicitWidth + 48)
    font.family: M3Theme.uiFont
    font.pixelSize: 14
    font.weight: Font.Bold
    opacity: control.enabled ? 1.0 : 0.42

    // Material 3 Expressive 彈簧物理縮放
    scale: control.pressed ? 0.95 : (control.hovered && control.enabled ? 1.015 : 1.0)
    Behavior on scale {
        NumberAnimation {
            duration: M3Theme.motionFast
            easing.type: Easing.OutBack
            easing.overshoot: 1.4
        }
    }

    background: Rectangle {
        radius: height / 2
        color: {
            if (!control.enabled) return M3Theme.surfaceContainerHighest
            if (control.filled) return control.hovered ? Qt.lighter(M3Theme.primary, 1.08) : M3Theme.primary
            if (control.tonal) return control.hovered ? Qt.lighter(M3Theme.secondaryContainer, 1.08) : M3Theme.secondaryContainer
            return control.hovered ? M3Theme.surfaceContainerHigh : "transparent"
        }
        border.width: (!control.filled && !control.tonal) ? 1 : 0
        border.color: control.enabled ? M3Theme.outlineVariant : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    contentItem: Text {
        id: labelText
        text: control.text
        font: control.font
        color: {
            if (!control.enabled) return M3Theme.outline
            if (control.filled) return M3Theme.textOnPrimary
            if (control.tonal) return M3Theme.textOnSecondaryContainer
            return M3Theme.primary
        }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
