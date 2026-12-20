import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "theme"
import "components"
import "i18n"

ApplicationWindow {
    id: root
    visible: true
    width: 1080
    height: 720
    title: "VelOS Installer"
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint

    onClosing: function(close) { if (backend && backend.isLiveMode) close.accepted = false }

    // 隱藏備援終端機快捷鍵（供進階使用者排錯，類似 Windows 安裝程式 Shift+F10）
    Shortcut {
        sequences: ["Ctrl+Alt+T", "Shift+F10"]
        context: Qt.ApplicationShortcut
        onActivated: if (backend) backend.open_terminal()
    }

    property int currentStep: 0
    property var stepHistory: [0]
    property bool userChangedTimezone: false
    property string btErrorText: ""

    QtObject {
        id: cfgObj
        property string timezone: "Asia/Taipei"
        property string locale: "zh_TW.UTF-8"
        property string installMode: "local"
        property string partitionMode: "erase"
        property string disk: ""
        property string efiPart: ""
        property bool formatEfi: false
        property string rootPart: ""
        property string homePart: ""
        property bool formatHome: false
        property int vtoySizeGib: 256
        property string vtoyMount: ""
        property string vtoyCustomDir: ""
        property string vtoyLang: I18n.lang
        property bool usbInstallSystem: true
        property bool usbCopyIso: false
        property string filesystem: "ext4"
        property string bootloader: "systemd-boot"
        property string hostname: "velos"
        property string displayName: ""
        property string username: ""
        property string password: ""
        property bool installWallpapers: true
        property var optionalSelections: ({})
    }
    property alias installConfig: cfgObj

    function isOptionalSelected(compId, defVal) {
        if (!compId) return false
        if (cfgObj.optionalSelections.hasOwnProperty(compId)) {
            return !!cfgObj.optionalSelections[compId]
        }
        return !!defVal
    }

    function toggleOptionalComponent(compId, defVal, compGroup) {
        var next = Object.assign({}, cfgObj.optionalSelections)
        var cur = isOptionalSelected(compId, defVal)
        var newVal = !cur
        if (newVal && compGroup && backend && backend.optionalComponents) {
            var comps = backend.optionalComponents
            for (var i = 0; i < comps.length; i++) {
                var c = comps[i]
                if (c && c.id !== compId && (c.group || "") === compGroup) {
                    next[c.id] = false
                }
            }
        }
        next[compId] = newVal
        cfgObj.optionalSelections = next
        if (compId === "wallpapers") {
            cfgObj.installWallpapers = newVal
        }
    }

    function toggleOptionalCategory(catId) {
        if (!backend || !backend.optionalComponents) return
        var comps = backend.optionalComponents
        var anySelected = false
        for (var i = 0; i < comps.length; i++) {
            var c = comps[i]
            if ((c.category || "other") === catId && isOptionalSelected(c.id, !!c.default)) {
                anySelected = true
                break
            }
        }
        var next = Object.assign({}, cfgObj.optionalSelections)
        for (var j = 0; j < comps.length; j++) {
            var item = comps[j]
            if ((item.category || "other") === catId) {
                var targetVal = anySelected ? false : !!item.preset
                next[item.id] = targetVal
                if (item.id === "wallpapers") {
                    cfgObj.installWallpapers = targetVal
                }
            }
        }
        cfgObj.optionalSelections = next
    }

    function getSelectedOptionalList() {
        var out = []
        if (!backend || !backend.optionalComponents) return out
        var comps = backend.optionalComponents
        for (var i = 0; i < comps.length; i++) {
            var c = comps[i]
            if (isOptionalSelected(c.id, !!c.default)) {
                out.push(c.id)
            }
        }
        return out
    }

    Connections {
        target: backend
        function onTimezoneDetected(tz) {
            if (!root.userChangedTimezone) {
                cfgObj.timezone = tz
            }
        }
        function onOptionalComponentsChanged() {
            if (!backend || !backend.optionalComponents) return
            var next = Object.assign({}, cfgObj.optionalSelections)
            var changed = false
            for (var i = 0; i < backend.optionalComponents.length; i++) {
                var c = backend.optionalComponents[i]
                if (c && c.id && !next.hasOwnProperty(c.id)) {
                    next[c.id] = !!c.default
                    changed = true
                }
            }
            if (changed) {
                cfgObj.optionalSelections = next
                if (next.hasOwnProperty("wallpapers")) {
                    cfgObj.installWallpapers = !!next["wallpapers"]
                }
            }
        }
    }

    function stepIndexForPage(pageName) {
        if (pageName.indexOf("WelcomePage") >= 0) return 0
        if (pageName.indexOf("ModePage") >= 0) return 1
        if (pageName.indexOf("PartitionPage") >= 0) return 2
        if (pageName.indexOf("LocalePage") >= 0) return 3
        if (pageName.indexOf("UserPage") >= 0) return 4
        if (pageName.indexOf("OptionalPage") >= 0) return 5
        if (pageName.indexOf("InstallPage") >= 0) return 6
        if (pageName.indexOf("FinishPage") >= 0) return 7
        return Math.max(0, stackView.depth)
    }

    function navigateTo(pageName, props) {
        var stepIdx = stepIndexForPage(pageName)
        stepHistory.push(stepIdx)
        root.currentStep = stepIdx
        var url = Qt.resolvedUrl("pages/" + pageName)
        if (props) stackView.push(url, props)
        else stackView.push(url)
    }

    function getConfigJson() {
        return JSON.stringify({
            "timezone": cfgObj.timezone, "locale": cfgObj.locale, "install_mode": cfgObj.installMode,
            "partition_mode": cfgObj.partitionMode, "disk": cfgObj.disk,
            "efi_part": cfgObj.efiPart, "format_efi": cfgObj.formatEfi,
            "root_part": cfgObj.rootPart, "home_part": cfgObj.homePart, "format_home": cfgObj.formatHome,
            "vtoy_size_gib": cfgObj.vtoySizeGib, "vtoy_mount": cfgObj.vtoyMount,
            "vtoy_custom_dir": cfgObj.vtoyCustomDir, "vtoy_lang": cfgObj.vtoyLang || I18n.lang,
            "usb_install_system": cfgObj.usbInstallSystem, "usb_copy_iso": cfgObj.usbCopyIso,
            "filesystem": cfgObj.filesystem, "bootloader": cfgObj.bootloader,
            "hostname": cfgObj.hostname, "display_name": cfgObj.displayName, "username": cfgObj.username,
            "password": cfgObj.password, "install_wallpapers": cfgObj.installWallpapers,
            "optional_components": getSelectedOptionalList(),
            "github_mirror": (typeof backend !== "undefined" && backend) ? backend.bestGithubMirror : "",
            "aur_url": (typeof backend !== "undefined" && backend) ? backend.bestAurUrl : "https://aur.archlinux.org"
        })
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        clip: true
        color: M3Theme.bg
        Behavior on color { ColorAnimation { duration: 250 } }

        // 柔和氛圍光暈
        Rectangle {
            width: 520; height: 520; radius: 260
            x: -100; y: -120
            color: M3Theme.isDark ? "#263b5ba9" : "#40b8c4ff"
        }
        Rectangle {
            width: 460; height: 460; radius: 230
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.rightMargin: -80; anchors.bottomMargin: -100
            color: M3Theme.isDark ? "#1f6750a4" : "#33d0bcff"
        }

        Item {
            id: sideNav
            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.margins: 24; width: 220

            ColumnLayout {
                anchors.fill: parent; spacing: 8
                Item { height: 8 }

                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 156; height: 52
                        Image {
                            id: brandLogo
                            anchors.fill: parent
                            source: Qt.resolvedUrl(M3Theme.isDark ? "assets/VelOS_Logo_Text_Dark.svg" : "assets/VelOS_Logo_Text.svg")
                            sourceSize: Qt.size(312, 104)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            visible: status === Image.Ready
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 38; height: 38; radius: 12; color: M3Theme.primaryContainer
                            visible: brandLogo.status !== Image.Ready
                            Text { anchors.centerIn: parent; text: "V"; color: M3Theme.textOnPrimaryContainer; font.pixelSize: 20; font.bold: true }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: I18n.tr(I18n.lang, "app_subtitle")
                        color: M3Theme.textOnSurfaceVariant
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                    }
                    Rectangle {
                        visible: backend && backend.testMode
                        Layout.alignment: Qt.AlignHCenter
                        radius: 10
                        color: M3Theme.tertiaryContainer
                        implicitHeight: 22
                        implicitWidth: testModeLbl.implicitWidth + 16
                        Text {
                            id: testModeLbl
                            anchors.centerIn: parent
                            text: "TEST MODE · DRY RUN"
                            color: M3Theme.textOnTertiaryContainer
                            font.family: M3Theme.uiFont
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }
                }

                Item { height: 20 }

                Repeater {
                    model: [
                        { step: "01", key: "step_01" }, { step: "02", key: "step_02" }, { step: "03", key: "step_03" },
                        { step: "04", key: "step_04" }, { step: "05", key: "step_05" }, { step: "06", key: "step_06" },
                        { step: "07", key: "step_07" }, { step: "08", key: "step_08" }
                    ]
                    Rectangle {
                        property bool isSkipped: (root.installConfig.installMode === "oem" && (index === 3 || index === 4)) || (root.installConfig.installMode === "usb_ventoy" && !root.installConfig.usbInstallSystem && (index === 3 || index === 4 || index === 5))
                        property bool isCurrent: root.currentStep === index
                        property bool isPassed: !isSkipped && root.currentStep > index
                        Layout.fillWidth: true; height: 48; radius: 24
                        color: isCurrent ? M3Theme.secondaryContainer : "transparent"
                        opacity: isSkipped ? 0.6 : 1.0

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
                            Rectangle {
                                width: 24; height: 24; radius: 12
                                color: isCurrent ? M3Theme.primary : (isPassed ? M3Theme.primaryContainer : M3Theme.surfaceContainerHigh)
                                Text {
                                    anchors.centerIn: parent; text: isSkipped ? "—" : (isPassed ? "✓" : modelData.step)
                                    color: isCurrent ? M3Theme.textOnPrimary : (isPassed ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurfaceVariant)
                                    font.pixelSize: 11; font.bold: true
                                }
                            }
                            Text {
                                text: I18n.tr(I18n.lang, modelData.key)
                                color: isCurrent ? M3Theme.textOnSecondaryContainer : (isPassed ? M3Theme.textOnSurface : M3Theme.textOnSurfaceVariant)
                                font.family: M3Theme.uiFont; font.pixelSize: 14; font.weight: isCurrent ? Font.DemiBold : Font.Normal
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: isSkipped
                                radius: 8
                                color: M3Theme.tertiaryContainer
                                implicitHeight: 20
                                implicitWidth: oobeTag.implicitWidth + 12
                                Text {
                                    id: oobeTag
                                    anchors.centerIn: parent
                                    text: "OOBE"
                                    color: M3Theme.textOnTertiaryContainer
                                    font.family: M3Theme.uiFont
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                AbstractButton {
                    id: btBtn
                    visible: backend ? backend.hasBluetooth : false
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: {
                        btErrorText = ""
                        btDialog.open()
                        if (backend) backend.scan_bluetooth()
                    }
                    background: Rectangle {
                        radius: 20
                        color: btBtn.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainerLow
                        border.color: M3Theme.outlineVariant
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                        Text { text: "ᛒ"; color: M3Theme.primary; font.pixelSize: 15; font.bold: true }
                        Text {
                            text: I18n.tr(I18n.lang, "bt_btn")
                            color: M3Theme.textOnSurface; font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold
                        }
                        Item { Layout.fillWidth: true }
                    }
                }

                Item { visible: backend ? backend.hasBluetooth : false; height: 4 }

                AbstractButton {
                    id: themeBtn
                    Layout.fillWidth: true
                    implicitHeight: 40
                    onClicked: M3Theme.isDark = !M3Theme.isDark
                    background: Rectangle {
                        radius: 20
                        color: themeBtn.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainerLow
                        border.color: M3Theme.outlineVariant
                    }
                    contentItem: RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                        Text { text: M3Theme.isDark ? "☀" : "☾"; color: M3Theme.primary; font.pixelSize: 15 }
                        Text {
                            text: M3Theme.isDark ? "Light Mode" : "Dark Mode"
                            color: M3Theme.textOnSurface; font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold
                        }
                        Item { Layout.fillWidth: true }
                    }
                }

                Item { height: 4 }
                Text { Layout.leftMargin: 14; text: "Build " + (backend ? backend.buildVersion : ""); color: M3Theme.outline; font.family: M3Theme.uiFont; font.pixelSize: 11 }
            }
        }

        Rectangle {
            anchors.left: sideNav.right; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.margins: 24; radius: M3Theme.radiusExtraLarge; color: M3Theme.surfaceContainer
            border.width: 1; border.color: M3Theme.outlineVariant
            clip: true

            StackView {
                id: stackView
                anchors.fill: parent
                anchors.margins: 36
                Component.onCompleted: {
                    stackView.push(Qt.resolvedUrl("pages/WelcomePage.qml"), StackView.Immediate)
                }

                onDepthChanged: {
                    if (depth < root.stepHistory.length) {
                        while (root.stepHistory.length > Math.max(1, depth)) {
                            root.stepHistory.pop()
                        }
                        root.currentStep = root.stepHistory[root.stepHistory.length - 1]
                    }
                }

                // Material You 流暢淡入 + 微幅位移頁面轉場動畫
                pushEnter: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "y"; from: 14; to: 0; duration: 240; easing.type: Easing.OutCubic }
                    }
                }
                pushExit: Transition {
                    NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 50; easing.type: Easing.Linear }
                }
                popEnter: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "y"; from: -14; to: 0; duration: 240; easing.type: Easing.OutCubic }
                    }
                }
                popExit: Transition {
                    NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 50; easing.type: Easing.Linear }
                }
            }
        }
    }

    Connections {
        target: backend
        function onBluetoothActionFinished(ok, msg) {
            if (ok) {
                root.btErrorText = ""
            } else {
                root.btErrorText = I18n.tr(I18n.lang, "bt_err").replace("%1", msg)
            }
        }
    }

    Popup {
        id: btDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(500, parent ? parent.width - 64 : 500)
        height: Math.min(480, parent ? parent.height - 64 : 480)
        padding: 24
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.94; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InCubic }
                NumberAnimation { property: "scale"; from: 1.0; to: 0.96; duration: 140; easing.type: Easing.InCubic }
            }
        }

        Overlay.modal: Rectangle {
            color: "#75000000"
            radius: 18
        }

        background: Rectangle {
            radius: M3Theme.radiusExtraLarge
            color: M3Theme.surfaceContainer
            border.width: 1
            border.color: M3Theme.outlineVariant
        }

        contentItem: ColumnLayout {
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: I18n.tr(I18n.lang, "bt_title")
                        color: M3Theme.textOnSurface
                        font.family: M3Theme.uiFont
                        font.pixelSize: 20
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr(I18n.lang, "bt_desc")
                        color: M3Theme.textOnSurfaceVariant
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
                M3Button {
                    text: I18n.tr(I18n.lang, "bt_scan")
                    filled: false
                    tonal: true
                    enabled: backend ? (!backend.bluetoothScanning && !backend.bluetoothBusy) : false
                    implicitHeight: 34
                    onClicked: if (backend) backend.scan_bluetooth()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: M3Theme.radiusLarge
                color: M3Theme.surfaceContainerLow
                border.width: 1
                border.color: M3Theme.outlineVariant
                clip: true

                ListView {
                    id: btList
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6
                    model: backend ? backend.bluetoothDevices : []
                    clip: true
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        width: btList.width - 6
                        height: 50
                        radius: 12
                        color: M3Theme.surfaceContainer

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 10
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: M3Theme.textOnSurface
                                    font.family: M3Theme.uiFont
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.mac
                                    color: M3Theme.textOnSurfaceVariant
                                    font.family: M3Theme.uiFont
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                visible: modelData.connected || modelData.paired
                                text: modelData.connected ? I18n.tr(I18n.lang, "bt_connected") : I18n.tr(I18n.lang, "bt_paired")
                                color: modelData.connected ? M3Theme.primary : M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                            M3Button {
                                visible: !modelData.connected
                                text: I18n.tr(I18n.lang, "bt_connect")
                                filled: true
                                enabled: backend ? !backend.bluetoothBusy : false
                                implicitHeight: 30
                                onClicked: {
                                    root.btErrorText = ""
                                    if (backend) backend.connect_bluetooth(modelData.mac)
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !backend || (backend.bluetoothDevices.length === 0)
                    text: (backend && backend.bluetoothScanning)
                        ? I18n.tr(I18n.lang, "bt_scanning")
                        : I18n.tr(I18n.lang, "bt_empty")
                    color: M3Theme.textOnSurfaceVariant
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                }
            }

            Text {
                visible: root.btErrorText !== ""
                Layout.fillWidth: true
                text: root.btErrorText
                color: M3Theme.danger
                font.family: M3Theme.uiFont
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                M3Button {
                    text: I18n.tr(I18n.lang, "bt_close")
                    filled: false
                    tonal: true
                    onClicked: btDialog.close()
                }
            }
        }
    }
}
