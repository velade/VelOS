import QtQuick
import QtQuick.Controls
import "../theme"

ComboBox {
    id: cb
    implicitHeight: 50
    textRole: "label"
    font.family: M3Theme.uiFont
    font.pixelSize: 13

    background: Rectangle {
        radius: M3Theme.radiusMedium
        color: cb.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainerLow
        border.width: cb.popup.visible ? 2 : 1
        border.color: cb.popup.visible ? M3Theme.primary : M3Theme.outlineVariant
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    contentItem: Text {
        leftPadding: 16
        rightPadding: 36
        text: cb.displayText
        color: M3Theme.textOnSurface
        font: cb.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: cb.width - width - 16
        y: (cb.height - height) / 2
        text: cb.popup.visible ? "▴" : "▾"
        color: M3Theme.primary
        font.pixelSize: 13
        font.bold: true
    }

    delegate: ItemDelegate {
        id: del
        width: cb.width
        implicitHeight: 44
        highlighted: cb.highlightedIndex === index
        background: Rectangle {
            radius: M3Theme.radiusSmall
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            color: del.highlighted
                ? M3Theme.primaryContainer
                : (del.hovered ? M3Theme.surfaceContainerHigh : "transparent")
        }
        contentItem: Text {
            leftPadding: 12
            text: modelData.label
            color: del.highlighted ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 13
            font.weight: del.highlighted ? Font.Bold : Font.Normal
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    popup: Popup {
        y: cb.height + 6
        width: cb.width
        implicitHeight: Math.min(contentItem.implicitHeight + 12, 260)
        padding: 6
        background: Rectangle {
            radius: M3Theme.radiusLarge
            color: M3Theme.surfaceContainer
            border.width: 1
            border.color: M3Theme.outlineVariant
        }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: cb.popup.visible ? cb.delegateModel : null
            currentIndex: cb.highlightedIndex
            spacing: 2
            ScrollIndicator.vertical: ScrollIndicator {}
        }
    }
}
