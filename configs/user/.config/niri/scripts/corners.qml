import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    // ================= 硬體模擬配置（1:1 繼承原環境變量） =================
    readonly property string cornerStyle: Quickshell.env("VEL_SCREEN_CORNER_STYLE") || "round"

    readonly property int cornerRadius: {
        const val = parseInt(Quickshell.env("VEL_SCREEN_CORNER_RADIUS"), 10);
        return (!isNaN(val) && val > 0) ? val : 20;
    }

    readonly property color cornerColor: {
        const raw = Quickshell.env("VEL_SCREEN_CORNER_COLOR");
        if (raw) {
            const parts = raw.split(",").map(s => parseFloat(s.trim()));
            if (parts.length === 4 && parts.every(n => !isNaN(n))) {
                return Qt.rgba(parts[0], parts[1], parts[2], parts[3]);
            }
        }
        return Qt.rgba(0, 0, 0, 1); // 默認純黑
    }
    // =====================================================================

    // 遍歷所有連接的顯示器
    Variants {
        model: Quickshell.screens

        Scope {
            required property var modelData
            property var targetScreen: modelData

            // 每個顯示器生成四個角落視窗
            Variants {
                model: [
                    {
                        top: true,
                        bottom: false,
                        left: true,
                        right: false,
                        type: "tl"
                    },
                    {
                        top: true,
                        bottom: false,
                        left: false,
                        right: true,
                        type: "tr"
                    },
                    {
                        top: false,
                        bottom: true,
                        left: true,
                        right: false,
                        type: "bl"
                    },
                    {
                        top: false,
                        bottom: true,
                        left: false,
                        right: true,
                        type: "br"
                    }
                ]

                PanelWindow {
                    required property var modelData
                    readonly property string cornerType: modelData.type
                    readonly property int size: root.cornerRadius

                    screen: targetScreen
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.namespace: "niri:corners"
                    exclusionMode: ExclusionMode.Ignore
                    color: "transparent"

                    anchors {
                        top: modelData.top
                        bottom: modelData.bottom
                        left: modelData.left
                        right: modelData.right
                    }

                    implicitWidth: size
                    implicitHeight: size

                    // === 滑鼠事件精準穿透（等效原 Cairo Region 遮罩） ===
                    // 整個正方形區域與透明挖空區做 Xor 異或，只保留黑邊本身接收點擊，其餘完全穿透
                    mask: Region {
                        x: 0
                        y: 0
                        width: size
                        height: size
                        intersection: Intersection.Xor

                        Region {
                            item: punchHoleMask
                        }
                    }

                    // 定義需要挖空（事件穿透）的區域形狀
                    Item {
                        id: punchHoleMask
                        visible: false
                        width: size
                        height: size

                        // 圓角模式下的內切四分之一圓區域
                        Rectangle {
                            visible: root.cornerStyle === "round"
                            width: size * 2
                            height: size * 2
                            radius: size
                            x: (cornerType === "tr" || cornerType === "br") ? -size : 0
                            y: (cornerType === "bl" || cornerType === "br") ? -size : 0
                        }

                        // 切角模式下的三角形穿透區（用 bounding rect 近似，視覺仍由下方 Shape 精準渲染）
                        Item {
                            visible: root.cornerStyle !== "round"
                            width: size
                            height: size
                        }
                    }

                    // === GPU 硬體抗鋸齒視覺渲染 ===
                    // 1. 圓角模式（round）
                    Shape {
                        anchors.fill: parent
                        visible: root.cornerStyle === "round"
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: -1
                            fillColor: root.cornerColor

                            startX: (cornerType === "tr" || cornerType === "br") ? size : 0
                            startY: (cornerType === "bl" || cornerType === "br") ? size : 0

                            PathLine {
                                x: (cornerType === "tl" || cornerType === "bl") ? size : 0
                                y: (cornerType === "bl" || cornerType === "br") ? size : 0
                            }
                            PathArc {
                                x: (cornerType === "tr" || cornerType === "br") ? size : 0
                                y: (cornerType === "tl" || cornerType === "tr") ? size : 0
                                radiusX: size
                                radiusY: size
                                direction: (cornerType === "tl" || cornerType === "br")
                                    ? PathArc.Counterclockwise
                                    : PathArc.Clockwise
                            }
                        }
                    }

                    // 2. 切角模式（chamfer）
                    Shape {
                        anchors.fill: parent
                        visible: root.cornerStyle !== "round"
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: -1
                            fillColor: root.cornerColor

                            startX: (cornerType === "tr" || cornerType === "br") ? size : 0
                            startY: (cornerType === "bl" || cornerType === "br") ? size : 0

                            PathLine {
                                x: (cornerType === "tl" || cornerType === "bl") ? size : 0
                                y: (cornerType === "bl" || cornerType === "br") ? size : 0
                            }
                            PathLine {
                                x: (cornerType === "tr" || cornerType === "br") ? size : 0
                                y: (cornerType === "tl" || cornerType === "tr") ? size : 0
                            }
                        }
                    }
                }
            }
        }
    }
}
