import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine
import "../theme"
import "../components"
import "../i18n"

Item {
    id: installPage
    property int currentPercent: 0
    property string currentStatus: I18n.tr(I18n.lang, "install_init")
    property bool showLogs: false
    property var slidesList: []
    property int currentSlideIndex: 0

    Component.onCompleted: {
        slidesList = backend.get_slides()
        currentPercent = backend.currentPercent
        if (backend.currentStatus !== "") {
            currentStatus = backend.currentStatus
        }
        var buffered = backend.get_buffered_logs()
        if (buffered !== "") {
            logArea.append(buffered)
        }
        backend.start_installation(root.getConfigJson())
    }

    // 自動輪播計時器（每 15 秒切換一張 HTML 卡片）
    Timer {
        id: slideTimer
        interval: 15000
        running: !installPage.showLogs && installPage.slidesList.length > 1
        repeat: true
        onTriggered: {
            installPage.currentSlideIndex = (installPage.currentSlideIndex + 1) % installPage.slidesList.length
        }
    }

    Connections {
        target: backend
        function onProgressChanged(percent, status) {
            currentPercent = percent
            currentStatus = status
        }
        function onLogReceived(line) {
            logArea.append(line)
        }
        function onInstallFinished(success, msg) {
            root.navigateTo("FinishPage.qml", { installSuccess: success, resultMessage: msg })
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 18

        // 頂部狀態與「顯示/收起日誌」切換按鈕
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: currentStatus
                color: M3Theme.textOnSurface
                font.family: M3Theme.uiFont
                font.pixelSize: 20
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            M3Button {
                text: installPage.showLogs ? I18n.tr(I18n.lang, "toggle_log_hide") : I18n.tr(I18n.lang, "toggle_log_show")
                filled: false
                tonal: true
                implicitHeight: 34
                onClicked: installPage.showLogs = !installPage.showLogs
            }

            Rectangle {
                implicitWidth: pctText.implicitWidth + 20
                implicitHeight: 34
                radius: 17
                color: M3Theme.primaryContainer
                Text {
                    id: pctText
                    anchors.centerIn: parent
                    text: currentPercent + "%"
                    color: M3Theme.textOnPrimaryContainer
                    font.pixelSize: 13
                    font.bold: true
                }
            }
        }

        // Material 3 進度條
        Rectangle {
            Layout.fillWidth: true
            height: 10
            radius: 5
            color: M3Theme.surfaceContainerHighest

            Rectangle {
                height: parent.height
                width: parent.width * (currentPercent / 100.0)
                radius: 5
                color: M3Theme.primary
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }

        // 主內容切換區：預設顯示 HTML 輪播卡片，點擊按鈕後切換為終端日誌
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // 1. HTML 輪播卡片視圖（預設顯示）
            Rectangle {
                visible: !installPage.showLogs
                anchors.fill: parent
                radius: M3Theme.radiusLarge
                color: M3Theme.surfaceContainerLow
                border.color: M3Theme.outlineVariant

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 28
                    spacing: 16

                    WebEngineView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        backgroundColor: "transparent"
                        url: slidesList.length > 0 ? (slidesList[currentSlideIndex].fileUrl + "?lang=" + I18n.lang) : "about:blank"
                    }

                    // 底部輪播指示圓點與手動切換
                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }

                        Row {
                            spacing: 8
                            Repeater {
                                model: slidesList.length
                                Rectangle {
                                    width: index === currentSlideIndex ? 24 : 8
                                    height: 8
                                    radius: 4
                                    color: index === currentSlideIndex ? M3Theme.primary : M3Theme.outlineVariant
                                    Behavior on width { NumberAnimation { duration: 200 } }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            currentSlideIndex = index
                                            slideTimer.restart()
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
            }

            // 2. 終端日誌輸出視圖（預設收起）
            Rectangle {
                visible: installPage.showLogs
                anchors.fill: parent
                radius: M3Theme.radiusLarge
                color: M3Theme.surfaceContainerLow
                border.color: M3Theme.outlineVariant

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    TextArea {
                        id: logArea
                        readOnly: true
                        color: M3Theme.textOnSurfaceVariant
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 12
                        wrapMode: TextEdit.Wrap
                        background: null
                    }
                }
            }
        }
    }
}
