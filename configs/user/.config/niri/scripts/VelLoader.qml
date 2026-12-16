import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    Component.onCompleted: Quickshell.watchFiles = false

    readonly property bool configMode: {
        const v = (Quickshell.env("VEL_LOADER_CONFIG") || "").toLowerCase();
        return v === "1" || v === "true" || v === "yes";
    }

    // 設定模式：開啟 Material You 圖形化設定視窗
    Loader {
        active: root.configMode
        source: "VelLoaderConfig.qml"
    }

    // 預設啟動模式：維持原本開機啟動與 Splash 邏輯
    Loader {
        active: !root.configMode
        sourceComponent: startupRunnerComponent
    }

    Component {
        id: startupRunnerComponent

        Scope {
            id: startupScope

            readonly property string loaderScript: Quickshell.env("HOME") + "/.config/niri/scripts/vel_loader.py"
            readonly property string loaderConfig: Quickshell.env("HOME") + "/.config/niri/configs/vel-loader-startup-list.json"
            readonly property int timeoutMs: 300000 // 300秒全局超時保護

            property bool loaderDone: false
            property string currentStage: ""
            property string statusText: ""
            property string slowTasks: ""
            property real progress: 0.0

            function finishLoader() {
                if (loaderDone)
                    return;
                loaderDone = true;
                timeoutTimer.stop();
                loaderProc.running = false;
                splash.close();
            }

            // 獨立的 Splash UI 模組（淡出完成後由 onClosed 徹底退出 VelLoader）
            VelSplash {
                id: splash
                statusText: startupScope.statusText
                slowTasks: startupScope.slowTasks
                progress: startupScope.progress
                onClosed: Qt.quit()
            }

            // IPC 接口：供外部查詢當前載入階段或強制結束
            IpcHandler {
                target: "loader"

                function stage(): string {
                    return startupScope.currentStage;
                }

                function forceClose() {
                    startupScope.finishLoader();
                }
            }

            // 核心啟動調度進程
            Process {
                id: loaderProc
                running: true
                command: ["python3", "-u", startupScope.loaderScript, startupScope.loaderConfig]
                stdout: SplitParser {
                    onRead: data => {
                        const line = data.trim();
                        if (line.startsWith("STAGE:")) {
                            startupScope.currentStage = line.slice(6);
                        } else if (line.startsWith("STATUS:")) {
                            startupScope.statusText = line.slice(7);
                        } else if (line.startsWith("SLOW:")) {
                            startupScope.slowTasks = line.slice(5);
                        } else if (line.startsWith("PROGRESS:")) {
                            const parts = line.slice(9).split("/");
                            if (parts.length === 2) {
                                const doneCount = Number(parts[0]);
                                const totalCount = Number(parts[1]);
                                if (totalCount > 0 && !isNaN(doneCount)) {
                                    startupScope.progress = Math.max(0.0, Math.min(1.0, doneCount / totalCount));
                                }
                            }
                        } else if (line === "DONE") {
                            startupScope.finishLoader();
                        }
                    }
                }
                onExited: code => {
                    startupScope.finishLoader();
                }
            }

            Timer {
                id: timeoutTimer
                running: true
                interval: startupScope.timeoutMs
                onTriggered: startupScope.finishLoader()
            }
        }
    }
}
