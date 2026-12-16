import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: rootSelect
    property var modelDataList: []
    property string selectedValue: ""
    property string searchPlaceholder: "輸入關鍵字篩選..."
    property bool isObjectModel: false

    signal itemPicked(string val)

    Layout.fillWidth: true
    spacing: 8

    M3TextField {
        id: filterInput
        Layout.fillWidth: true
        implicitHeight: 44
        placeholderText: rootSelect.searchPlaceholder
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: M3Theme.radiusMedium
        color: M3Theme.surfaceContainerLow
        border.color: M3Theme.outlineVariant
        clip: true

        ListView {
            id: listView
            anchors.fill: parent
            anchors.margins: 6
            spacing: 4
            clip: true
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            model: {
                var q = filterInput.text.trim().toLowerCase()
                if (q === "") return rootSelect.modelDataList
                var filtered = []
                for (var i = 0; i < rootSelect.modelDataList.length; i++) {
                    var item = rootSelect.modelDataList[i]
                    var textToSearch = rootSelect.isObjectModel ? item.label : item
                    if (textToSearch.toLowerCase().indexOf(q) !== -1) {
                        filtered.push(item)
                    }
                }
                return filtered
            }

            delegate: AbstractButton {
                property string itemCode: rootSelect.isObjectModel ? modelData.code : modelData
                property string itemLabel: rootSelect.isObjectModel ? modelData.label : modelData
                property bool isSelected: rootSelect.selectedValue === itemCode

                width: listView.width
                height: 40
                onClicked: rootSelect.itemPicked(itemCode)

                background: Rectangle {
                    radius: M3Theme.radiusSmall
                    color: isSelected ? M3Theme.primaryContainer : (hovered ? M3Theme.surfaceContainerHigh : "transparent")
                }

                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    Text {
                        text: itemLabel
                        color: isSelected ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurface
                        font.family: M3Theme.uiFont
                        font.pixelSize: 13
                        font.weight: isSelected ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: isSelected
                        text: "✓"
                        color: M3Theme.textOnPrimaryContainer
                        font.bold: true
                    }
                }
            }
        }
    }
}
