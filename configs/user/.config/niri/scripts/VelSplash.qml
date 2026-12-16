import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// 獨立的 Splash UI 模組（由 VelLoader 載入並控制生命週期）
Scope {
    id: root

    readonly property string assetDir: Quickshell.env("HOME") + "/.config/niri/assets"
    property string targetImage: ""
    property string statusText: ""
    property string slowTasks: ""
    property real progress: 0.0
    property bool showProgress: false
    property bool isFadingOut: false

    signal closed()

    // 由外部（VelLoader）呼叫以觸發退場淡出
    function close() {
        if (isFadingOut)
            return;
        isFadingOut = true;
        exitTimer.start();
    }

    // 動畫播放完畢（420ms）後通知父級結束
    Timer {
        id: exitTimer
        interval: 420
        onTriggered: root.closed()
    }

    // 啟動超過 5 秒才顯示簡約進度條
    Timer {
        id: progressDelayTimer
        running: !root.isFadingOut
        interval: 5000
        onTriggered: root.showProgress = true
    }

    // 啟動時尋找素材（支援 splash 或 splash.*）
    Process {
        id: findAssetProc
        running: true
        command: ["sh", "-c", "if [ -f \"$1/splash\" ]; then echo \"$1/splash\"; else find \"$1\" -maxdepth 1 -type f -name 'splash.*' | head -n 1; fi", "--", root.assetDir]
        stdout: SplitParser {
            onRead: data => {
                const path = data.trim();
                if (path !== "") {
                    root.targetImage = "file://" + path;
                }
            }
        }
    }

    // 多屏全屏 Overlay 視窗（自動遍歷所有連接的顯示器）
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            // 原生 Wayland LayerShell 設置：Overlay 層、全屏錨定、不佔用排版空間
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "niri:splash"
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"

            // 全屏純黑底板，讓黑底與居中圖片作為一個整體同步淡入淡出
            Rectangle {
                id: container
                anchors.fill: parent
                color: "#f5f5f5"

                // 屏蔽滑鼠游標顯示
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.BlankCursor
                }

                opacity: root.isFadingOut ? 0.0 : (splashImg.status === Image.Ready || root.targetImage === "" ? 1.0 : 0.0)

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.isFadingOut ? 400 : 250
                        easing.type: Easing.InOutCubic
                    }
                }

                // 圖片顯示：最大 100% 物理像素點對點居中，超過螢幕 70% 時等比縮放到螢幕物理解析度的 70% 以內
                Image {
                    id: splashImg
                    anchors.centerIn: parent
                    source: root.targetImage
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false

                    // 計算圖片在當前螢幕縮放比下的 100% 物理像素對應邏輯寬高
                    readonly property real dpr: Screen.devicePixelRatio || 1.0
                    readonly property real nativeW: implicitWidth / dpr
                    readonly property real nativeH: implicitHeight / dpr

                    readonly property real fitScale: (nativeW > 0 && nativeH > 0) ? Math.min(1.0, (parent.width * 0.7) / nativeW, (parent.height * 0.7) / nativeH) : 1.0

                    width: nativeW * fitScale
                    height: nativeH * fitScale
                }

                // 等待超過 30 秒時顯示橙色邊框提示
                Rectangle {
                    id: slowHintBox
                    visible: root.slowTasks !== ""
                    anchors {
                        bottom: progressTrack.visible ? progressTrack.top : (statusLabel.visible ? statusLabel.top : parent.bottom)
                        bottomMargin: 12
                        horizontalCenter: parent.horizontalCenter
                    }
                    width: Math.min(slowHintText.implicitWidth + 28, parent.width * 0.85)
                    height: slowHintText.implicitHeight + 16
                    color: "#1a1208"
                    border.color: "#f59e0b"
                    border.width: 1
                    radius: 6

                    Text {
                        id: slowHintText
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, slowHintBox.width - 24)
                        text: "等待「" + root.slowTasks + "」已超過 30 秒，可按 Mod+Esc 強制關閉(若移除了此按鍵綁定，請等待5分鐘超時後自動終止)。\n提示：請檢查啟動列表的 wait 模式已正確設定。"
                        color: "#fbbf24"
                        font.pixelSize: 12
                        lineHeight: 1.35
                        wrapMode: Text.Wrap
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                // 超過 5 秒後顯示：蘋果風格簡約白線進度條（統計 steps 序列進度）
                Rectangle {
                    id: progressTrack
                    opacity: root.showProgress ? 1.0 : 0.0
                    visible: opacity > 0
                    anchors {
                        bottom: statusLabel.visible ? statusLabel.top : parent.bottom
                        bottomMargin: statusLabel.visible ? 12 : 34
                        horizontalCenter: parent.horizontalCenter
                    }
                    width: Math.min(240, parent.width * 0.35)
                    height: 6
                    radius: 3
                    color: "#d4d4d8"

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 300
                            easing.type: Easing.InOutCubic
                        }
                    }

                    Rectangle {
                        id: progressFill
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                            margins: 1
                        }
                        width: Math.max(0, (parent.width - 2) * Math.max(0, Math.min(1, root.progress)))
                        radius: height / 2
                        color: "#ffffff"

                        Behavior on width {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }

                // 螢幕底部灰色小字：顯示當前啟動進程
                Text {
                    id: statusLabel
                    anchors {
                        bottom: parent.bottom
                        bottomMargin: 28
                        horizontalCenter: parent.horizontalCenter
                    }
                    width: Math.min(implicitWidth, parent.width * 0.85)
                    text: root.statusText
                    visible: root.statusText !== ""
                    color: "#7a7a7a"
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
