import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    property var allTimezones: []
    property var allLocales: []

    Component.onCompleted: {
        if (backend) {
            allTimezones = backend.get_timezones()
            allLocales = backend.get_locales()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        Text {
            text: I18n.tr(I18n.lang, "locale_title")
            color: M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 28
            font.bold: true
        }

        Text {
            text: I18n.tr(I18n.lang, "locale_desc")
            color: M3Theme.textOnSurfaceVariant
            font.family: M3Theme.uiFont
            font.pixelSize: 14
        }

        // 雙欄對稱設計：左側全球時區搜尋列表，右側全球完整語系 (Locale) 搜尋列表
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                Text {
                    text: I18n.tr(I18n.lang, "timezone_label") + " (" + root.installConfig.timezone + ")"
                    color: M3Theme.primary
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                M3FilterSelect {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    modelDataList: allTimezones
                    selectedValue: root.installConfig.timezone
                    isObjectModel: false
                    searchPlaceholder: "Search timezone (e.g. Asia/Shanghai, Tokyo, UTC)..."
                    onItemPicked: function(val) { root.userChangedTimezone = true; root.installConfig.timezone = val }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 8

                Text {
                    text: I18n.tr(I18n.lang, "locale_label") + " (" + root.installConfig.locale + ")"
                    color: M3Theme.primary
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                M3FilterSelect {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    modelDataList: allLocales
                    selectedValue: root.installConfig.locale
                    isObjectModel: true
                    searchPlaceholder: "Search locale (e.g. zh_TW, zh_CN, en_US, ja_JP)..."
                    onItemPicked: function(val) { root.installConfig.locale = val }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            M3Button { text: I18n.tr(I18n.lang, "btn_next"); filled: true; onClicked: root.navigateTo("UserPage.qml") }
        }
    }
}
