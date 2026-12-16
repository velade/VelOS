import QtQuick
import QtQuick.Controls
import "../theme"

TextField {
    id: field
    implicitHeight: 52
    leftPadding: 18
    rightPadding: 18
    color: M3Theme.textOnSurface
    placeholderTextColor: M3Theme.outline
    font.family: M3Theme.uiFont
    font.pixelSize: 14
    selectionColor: M3Theme.primaryContainer
    selectedTextColor: M3Theme.textOnPrimaryContainer

    background: Rectangle {
        radius: M3Theme.radiusMedium
        color: field.activeFocus ? M3Theme.surfaceContainer : M3Theme.surfaceContainerLow
        border.width: field.activeFocus ? 2 : 1
        border.color: field.activeFocus ? M3Theme.primary : M3Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }
    }
}
