import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "../theme"
import "../components"
import "../i18n"

Item {
    id: finishPage
    property bool installSuccess: true
    property string exportStatusMsg: ""
    property bool exportStatusOk: false

    FolderDialog {
        id: exportLogDialog
        title: I18n.tr(I18n.lang, "log_export_dlg")
        onAccepted: {
            var dir = selectedFolder.toString().replace(/^file:\/\//, "")
            var res = backend.export_install_log(dir)
            finishPage.exportStatusOk = !!res.ok
            finishPage.exportStatusMsg = res.ok
                ? I18n.tr(I18n.lang, "log_exported").replace("%1", res.path)
                : (res.error || "Export failed")
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        Item { Layout.fillHeight: installSuccess }

        Rectangle {
            width: 64; height: 64; radius: 32
            color: installSuccess ? M3Theme.successContainer : M3Theme.dangerContainer
            Layout.alignment: Qt.AlignHCenter
            Text {
                anchors.centerIn: parent
                text: installSuccess ? "✓" : "!"
                color: installSuccess ? M3Theme.textOnSuccessContainer : M3Theme.textOnDangerContainer
                font.pixelSize: 28
                font.bold: true
            }
        }

        Text {
            text: installSuccess ? I18n.tr(I18n.lang, "finish_ok_title") : I18n.tr(I18n.lang, "finish_err_title")
            color: M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 28
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: installSuccess ? I18n.tr(I18n.lang, "finish_ok_msg") : I18n.tr(I18n.lang, "finish_err_msg")
            color: M3Theme.textOnSurfaceVariant
            font.family: M3Theme.uiFont
            font.pixelSize: 14
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        // 安裝成功時顯示「重啟前你需要知道」醒目提示卡片
        Rectangle {
            visible: installSuccess
            Layout.fillWidth: true
            Layout.preferredHeight: tipsCol.implicitHeight + 32
            radius: M3Theme.radiusLarge
            color: M3Theme.surfaceContainerLow
            border.width: 2
            border.color: M3Theme.primary

            ColumnLayout {
                id: tipsCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    spacing: 10
                    Rectangle {
                        width: 24; height: 24; radius: 12
                        color: M3Theme.primaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "!"
                            color: M3Theme.textOnPrimaryContainer
                            font.pixelSize: 14
                            font.bold: true
                        }
                    }
                    Text {
                        text: I18n.tr(I18n.lang, "finish_tips_title")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 16
                        font.bold: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: M3Theme.outlineVariant
                }

                Repeater {
                    model: ["finish_tip1", "finish_tip2", "finish_tip3", "finish_tip4"]
                    Text {
                        text: I18n.tr(I18n.lang, modelData)
                        color: index === 0 ? M3Theme.primary : M3Theme.textOnSurface
                        font.family: M3Theme.uiFont
                        font.pixelSize: 13
                        font.bold: index === 0
                        lineHeight: 1.45
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }

        // 安裝失敗時自動顯示最後 35 行關鍵報錯日誌
        Rectangle {
            visible: !installSuccess
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: M3Theme.radiusMedium
            color: M3Theme.surfaceContainerLow
            border.color: M3Theme.danger

            ScrollView {
                anchors.fill: parent
                anchors.margins: 12
                TextArea {
                    readOnly: true
                    text: !installSuccess ? backend.get_last_logs() : ""
                    color: M3Theme.textOnSurfaceVariant
                    font.family: "JetBrainsMono Nerd Font, monospace"
                    font.pixelSize: 11
                    wrapMode: TextEdit.Wrap
                    background: null
                }
            }
        }

        Text {
            visible: !installSuccess && finishPage.exportStatusMsg !== ""
            text: finishPage.exportStatusMsg
            color: finishPage.exportStatusOk ? M3Theme.primary : M3Theme.danger
            font.family: M3Theme.uiFont
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: installSuccess }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16
            M3Button {
                visible: !installSuccess
                text: I18n.tr(I18n.lang, "btn_export_log")
                filled: false
                tonal: true
                onClicked: exportLogDialog.open()
            }
            M3Button {
                visible: !installSuccess
                text: I18n.tr(I18n.lang, "btn_retry")
                filled: false
                tonal: true
                onClicked: stackView.pop(null)
            }
            M3Button {
                text: I18n.tr(I18n.lang, "btn_reboot")
                filled: true
                onClicked: backend.reboot_system()
            }
        }
    }
}
