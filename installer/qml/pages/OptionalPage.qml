import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    id: page

    property var expandedCats: ({})
    property bool showReplaceWarn: false
    property bool replaceWarnAcked: false

    function locText(obj, fallback) {
        if (!obj) return fallback || ""
        return obj[I18n.lang] || obj["en_US"] || obj["zh_TW"] || fallback || ""
    }

    function isCatExpanded(catId, defaultExp) {
        if (expandedCats.hasOwnProperty(catId)) return !!expandedCats[catId]
        return !!defaultExp
    }

    function toggleCat(catId, defaultExp) {
        var cur = isCatExpanded(catId, defaultExp)
        if (!cur && catId === "replace" && !replaceWarnAcked) {
            showReplaceWarn = true
            return
        }
        var next = Object.assign({}, expandedCats)
        next[catId] = !cur
        expandedCats = next
    }

    function componentsForCat(catId) {
        var list = []
        if (!backend || !backend.optionalComponents) return list
        var all = backend.optionalComponents
        for (var i = 0; i < all.length; i++) {
            if ((all[i].category || "other") === catId) {
                list.push(all[i])
            }
        }
        return list
    }

    function selectedCountForCat(catId) {
        var _dep = root.installConfig.optionalSelections
        var items = componentsForCat(catId)
        var cnt = 0
        for (var i = 0; i < items.length; i++) {
            if (root.isOptionalSelected(items[i].id, !!items[i].default)) cnt++
        }
        return cnt
    }

    Component.onCompleted: {
        if (backend && backend.optionalComponents.length === 0 && !backend.optionalLoading) {
            backend.fetch_optional_components()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: I18n.tr(I18n.lang, "opt_title")
                    color: M3Theme.textOnSurface
                    font.family: M3Theme.uiFont
                    font.pixelSize: 28
                    font.bold: true
                }
                Text {
                    Layout.fillWidth: true
                    text: I18n.tr(I18n.lang, "opt_desc")
                    color: M3Theme.textOnSurfaceVariant
                    font.family: M3Theme.uiFont
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                }
            }
            M3Button {
                text: I18n.tr(I18n.lang, "opt_refresh")
                filled: false
                tonal: true
                enabled: backend && !backend.optionalLoading
                onClicked: backend.fetch_optional_components()
            }
        }

        RowLayout {
            visible: backend && backend.optionalLoading
            Layout.fillWidth: true
            spacing: 10
            BusyIndicator { running: true; implicitWidth: 22; implicitHeight: 22 }
            Text {
                text: I18n.tr(I18n.lang, "opt_loading")
                color: M3Theme.textOnSurfaceVariant
                font.family: M3Theme.uiFont
                font.pixelSize: 13
            }
        }

        Text {
            visible: backend && !backend.optionalLoading && backend.optionalError !== "" && backend.optionalComponents.length === 0
            Layout.fillWidth: true
            text: I18n.tr(I18n.lang, "opt_err")
            color: M3Theme.danger
            font.family: M3Theme.uiFont
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        ScrollView {
            id: optScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            contentWidth: availableWidth

            ColumnLayout {
                width: optScroll.availableWidth
                spacing: 10

                Repeater {
                    model: backend ? backend.optionalCategories : []
                    delegate: Rectangle {
                        id: catBox
                        required property var modelData
                        property string catId: modelData.id || ""
                        property bool catSelectable: modelData.selectable !== false
                        property var catItems: page.componentsForCat(catId)
                        property bool expanded: page.isCatExpanded(catId, !!modelData.expanded)
                        property int selCount: page.selectedCountForCat(catId)
                        property bool catChecked: selCount > 0

                        Layout.fillWidth: true
                        radius: M3Theme.radiusLarge
                        color: catChecked ? M3Theme.primaryContainer : M3Theme.surfaceContainerHigh
                        border.width: catChecked ? 2 : 1
                        border.color: catChecked ? M3Theme.primary : M3Theme.outlineVariant
                        implicitHeight: catCol.implicitHeight + 22

                        ColumnLayout {
                            id: catCol
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                // 整組套用預設規則的點擊區（replace 類別僅供展開單獨選）
                                AbstractButton {
                                    Layout.fillWidth: true
                                    implicitHeight: hdrTextCol.implicitHeight + 6
                                    enabled: catBox.catSelectable
                                    onClicked: {
                                        if (catBox.catSelectable) {
                                            root.toggleOptionalCategory(catBox.catId)
                                        } else {
                                            page.toggleCat(catBox.catId, !!catBox.modelData.expanded)
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 4
                                        spacing: 12

                                        Rectangle {
                                            visible: catBox.catSelectable
                                            width: 22; height: 22; radius: 11
                                            color: catBox.catChecked ? M3Theme.primary : "transparent"
                                            border.width: 2
                                            border.color: catBox.catChecked ? M3Theme.primary : M3Theme.outline
                                            Text {
                                                anchors.centerIn: parent
                                                visible: catBox.catChecked
                                                text: "✓"
                                                color: M3Theme.textOnPrimary
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        ColumnLayout {
                                            id: hdrTextCol
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                Layout.fillWidth: true
                                                text: page.locText(catBox.modelData.name, catBox.catId)
                                                color: catBox.catChecked ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurface
                                                font.family: M3Theme.uiFont
                                                font.pixelSize: 15
                                                font.bold: true
                                                wrapMode: Text.WordWrap
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: page.locText(catBox.modelData.desc, "")
                                                color: catBox.catChecked ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurfaceVariant
                                                opacity: catBox.catChecked ? 0.85 : 1.0
                                                font.family: M3Theme.uiFont
                                                font.pixelSize: 12
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: catBox.catItems.length > 1
                                    radius: 10
                                    color: catBox.selCount > 0 ? M3Theme.primary : M3Theme.surfaceContainer
                                    implicitHeight: 24
                                    implicitWidth: countLbl.implicitWidth + 16
                                    Text {
                                        id: countLbl
                                        anchors.centerIn: parent
                                        text: catBox.selCount + " / " + catBox.catItems.length
                                        color: catBox.selCount > 0 ? M3Theme.textOnPrimary : M3Theme.textOnSurfaceVariant
                                        font.family: M3Theme.uiFont
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }

                                M3Button {
                                    visible: catBox.catItems.length > 1
                                    text: catBox.expanded ? "▾" : "▸"
                                    filled: false
                                    tonal: true
                                    implicitHeight: 32
                                    implicitWidth: 40
                                    onClicked: page.toggleCat(catBox.catId, !!catBox.modelData.expanded)
                                }
                            }

                            ColumnLayout {
                                visible: catBox.expanded && catBox.catItems.length > 1
                                Layout.fillWidth: true
                                spacing: 8

                                Repeater {
                                    model: (catBox.expanded && catBox.catItems.length > 1) ? catBox.catItems : []
                                    delegate: M3OptionCard {
                                        Layout.fillWidth: true
                                        required property var modelData
                                        property string compId: modelData.id || ""
                                        property bool defVal: !!modelData.default
                                        title: page.locText(modelData.name, compId)
                                        subtitle: page.locText(modelData.desc, "")
                                        selected: root.isOptionalSelected(compId, defVal)
                                        onClicked: root.toggleOptionalComponent(compId, defVal, modelData.group || "")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; onClicked: stackView.pop() }
            Item { Layout.fillWidth: true }
            M3Button {
                text: I18n.tr(I18n.lang, "btn_deploy")
                filled: true
                onClicked: root.navigateTo("InstallPage.qml")
            }
        }
    }

    // 展開「預裝軟體替換」前的動畫警告彈窗（覆蓋整個視窗，而非僅限右側內容區）
    Rectangle {
        parent: Overlay.overlay
        opacity: page.showReplaceWarn ? 1.0 : 0.0
        visible: opacity > 0.01
        enabled: page.showReplaceWarn
        anchors.fill: parent
        color: "#75000000"
        radius: 18
        z: 100

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(480, parent.width - 60)
            radius: M3Theme.radiusXLarge
            color: M3Theme.surfaceContainer
            border.width: 1
            border.color: M3Theme.outlineVariant
            implicitHeight: warnCol.implicitHeight + 40
            scale: page.showReplaceWarn ? 1.0 : 0.92
            transformOrigin: Item.Center

            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            ColumnLayout {
                id: warnCol
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr(I18n.lang, "opt_replace_warn_t")
                    color: M3Theme.danger
                    font.family: M3Theme.uiFont
                    font.pixelSize: 17
                    font.bold: true
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr(I18n.lang, "opt_replace_warn_d")
                    color: M3Theme.textOnSurfaceVariant
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    M3Button {
                        text: I18n.tr(I18n.lang, "opt_replace_warn_cancel")
                        filled: false
                        tonal: true
                        onClicked: page.showReplaceWarn = false
                    }
                    M3Button {
                        text: I18n.tr(I18n.lang, "opt_replace_warn_ok")
                        filled: true
                        onClicked: {
                            page.replaceWarnAcked = true
                            page.showReplaceWarn = false
                            var next = Object.assign({}, page.expandedCats)
                            next["replace"] = true
                            page.expandedCats = next
                        }
                    }
                }
            }
        }
    }
}
