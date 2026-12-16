import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

AbstractButton {
    id: card
    property string title: ""
    property string subtitle: ""
    property bool selected: false

    Layout.fillWidth: true
    implicitHeight: 72
    padding: 0
    leftPadding: 20
    rightPadding: 20

    // Material 3 Expressive 彈簧按壓與懸停微浮
    scale: card.pressed ? 0.975 : (card.hovered ? 1.006 : 1.0)
    Behavior on scale {
        NumberAnimation {
            duration: M3Theme.motionFast
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
    }

    background: Rectangle {
        radius: M3Theme.radiusMedium
        color: card.selected ? M3Theme.primaryContainer : (card.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainerLow)
        border.width: card.selected ? 2 : 1
        border.color: card.selected ? M3Theme.primary : M3Theme.outlineVariant

        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
    }

    contentItem: RowLayout {
        spacing: 14

        Rectangle {
            width: 22
            height: 22
            radius: 11
            color: "transparent"
            border.width: 2
            border.color: card.selected ? M3Theme.primary : M3Theme.outline
            Layout.alignment: Qt.AlignVCenter
            Behavior on border.color { ColorAnimation { duration: 150 } }

            Rectangle {
                anchors.centerIn: parent
                width: 12
                height: 12
                radius: 6
                color: M3Theme.primary
                scale: card.selected ? 1.0 : 0.0
                Behavior on scale {
                    NumberAnimation {
                        duration: M3Theme.motionFast
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.6
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 3

            Text {
                text: card.title
                color: card.selected ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurface
                font.family: M3Theme.uiFont
                font.pixelSize: 15
                font.weight: card.selected ? Font.Bold : Font.DemiBold
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
            }
            Text {
                text: card.subtitle
                visible: card.subtitle !== ""
                color: card.selected ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurfaceVariant
                opacity: card.selected ? 0.88 : 1.0
                font.family: M3Theme.uiFont
                font.pixelSize: 12
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
            }
        }
    }
}
