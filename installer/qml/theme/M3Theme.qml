pragma Singleton
import QtQuick

QtObject {
    property bool isDark: false
    property string uiFont: "PingFang TC, PingFang SC, Noto Sans CJK TC, sans-serif"
    property string monoFont: "JetBrains Mono, Noto Sans Mono CJK TC, monospace"

    // Material 3 Expressive 動態色板（高對比層次、Tertiary 強調色與磨砂透光）
    readonly property color bg: isDark ? "#101218" : "#ecf0fa"
    readonly property color glassBackdrop: isDark ? "#de151821" : "#d6ffffff"
    readonly property color surface: isDark ? "#171922" : "#f7f9ff"
    readonly property color surfaceDim: isDark ? "#11131a" : "#dfe4f2"
    readonly property color surfaceBright: isDark ? "#2c303d" : "#ffffff"
    readonly property color surfaceContainerLow: isDark ? "#b81c1f29" : "#ccffffff"
    readonly property color surfaceContainer: isDark ? "#cf222531" : "#e6f4f7ff"
    readonly property color surfaceContainerHigh: isDark ? "#e62c303e" : "#e3e8f6"
    readonly property color surfaceContainerHighest: isDark ? "#f2373b4a" : "#d5dced"

    readonly property color primary: isDark ? "#b6c4ff" : "#3454a8"
    readonly property color textOnPrimary: isDark ? "#162960" : "#ffffff"
    readonly property color primaryContainer: isDark ? "#334785" : "#d9e2ff"
    readonly property color textOnPrimaryContainer: isDark ? "#e0e6ff" : "#00164a"

    readonly property color secondary: isDark ? "#c0c6dd" : "#535d78"
    readonly property color secondaryContainer: isDark ? "#3c4459" : "#dce2f9"
    readonly property color textOnSecondaryContainer: isDark ? "#e0e6fb" : "#12192c"

    // M3 Expressive 新增 Tertiary 強調色，強化視覺節奏與焦點
    readonly property color tertiary: isDark ? "#efb8c8" : "#86466d"
    readonly property color tertiaryContainer: isDark ? "#63324e" : "#ffd8ec"
    readonly property color textOnTertiaryContainer: isDark ? "#ffd8ec" : "#370727"

    readonly property color textOnSurface: isDark ? "#e6e6ee" : "#171a22"
    readonly property color textOnSurfaceVariant: isDark ? "#c4c6d2" : "#444752"
    readonly property color outline: isDark ? "#8e909d" : "#747682"
    readonly property color outlineVariant: isDark ? "#4d4e5466" : "#66c2c6d4"

    readonly property color successContainer: isDark ? "#1b4d2b" : "#cff7d6"
    readonly property color textOnSuccessContainer: isDark ? "#b8f397" : "#002109"
    readonly property color danger: isDark ? "#ffb4ab" : "#ba1a1a"
    readonly property color dangerContainer: isDark ? "#690005" : "#ffdad6"
    readonly property color textOnDangerContainer: isDark ? "#ffdad6" : "#410002"

    // Material 3 Expressive 擴展圓角尺度（支援 Shape Morphing）
    readonly property int radiusSmall: 10
    readonly property int radiusMedium: 16
    readonly property int radiusLarge: 24
    readonly property int radiusXLarge: 32
    readonly property int radiusExtraLarge: 32

    // Material 3 Expressive 彈簧物理動態時長
    readonly property int motionFast: 180
    readonly property int motionMedium: 260
    readonly property int motionSlow: 380
}
