import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    id: page

    function syncDefaults() {
        if (backend.disks.length > 0) {
            var idx = backend.recommendedDiskIndex
            if (idx < 0 || idx >= backend.disks.length) idx = 0
            if (root.installConfig.disk === "") {
                root.installConfig.disk = backend.disks[idx].path
                diskBox.currentIndex = idx
            } else {
                for (var i = 0; i < backend.disks.length; i++) {
                    if (backend.disks[i].path === root.installConfig.disk) {
                        diskBox.currentIndex = i
                        break
                    }
                }
            }
        }
        if (backend.partitions.length > 0) {
            if (root.installConfig.efiPart === "") {
                for (var j = 0; j < backend.partitions.length; j++) {
                    if (backend.partitions[j].isEfiCandidate) {
                        root.installConfig.efiPart = backend.partitions[j].path
                        break
                    }
                }
            }
            for (var je = 0; je < backend.partitions.length; je++) {
                if (backend.partitions[je].path === root.installConfig.efiPart) {
                    efiBox.currentIndex = je
                    break
                }
            }

            if (root.installConfig.rootPart === "") {
                for (var k = 0; k < backend.partitions.length; k++) {
                    var p = backend.partitions[k]
                    if (p.path !== root.installConfig.efiPart && !p.tooSmallForRoot) {
                        root.installConfig.rootPart = p.path
                        break
                    }
                }
            }
            for (var kr = 0; kr < backend.partitions.length; kr++) {
                if (backend.partitions[kr].path === root.installConfig.rootPart) {
                    rootBox.currentIndex = kr
                    break
                }
            }

            var homeIdx = 0
            if (root.installConfig.homePart !== "") {
                for (var kh = 0; kh < page.homeModel.length; kh++) {
                    if (page.homeModel[kh].path === root.installConfig.homePart) {
                        homeIdx = kh
                        break
                    }
                }
            }
            homeBox.currentIndex = homeIdx
        }
        if (root.installConfig.installMode === "usb_ventoy" && backend.usbDisks.length > 0) {
            var uIdx = -1
            for (var ui = 0; ui < backend.usbDisks.length; ui++) {
                if (backend.usbDisks[ui].path === root.installConfig.disk) { uIdx = ui; break }
            }
            if (uIdx < 0) {
                uIdx = 0
                for (var uj = 0; uj < backend.usbDisks.length; uj++) {
                    if (!backend.usbDisks[uj].tooSmall) { uIdx = uj; break }
                }
                root.installConfig.disk = backend.usbDisks[uIdx].path
                root.installConfig.vtoySizeGib = backend.usbDisks[uIdx].recommendedVtoyGiB
            }
            usbBox.currentIndex = uIdx
            page.maybeAutoBenchmark()
        }
        if (root.installConfig.installMode === "vtoy_image" && backend.vtoyTargets.length > 0) {
            if (root.installConfig.vtoyMount === "") {
                root.installConfig.vtoyMount = backend.vtoyTargets[0].mountPoint
                vtoyTargetBox.currentIndex = 0
                root.installConfig.vtoySizeGib = backend.vtoyTargets[0].recommendedVtoyGiB
            }
        }
    }

    property bool isPortableMode: root.installConfig.installMode === "usb_ventoy" || root.installConfig.installMode === "vtoy_image"
    property string lastBenchDisk: ""
    property bool benchRunning: false
    property string benchGrade: ""
    property string benchMessage: ""

    function maybeAutoBenchmark() {
        if (root.installConfig.installMode !== "usb_ventoy") return
        if (root.installConfig.disk === "" || root.installConfig.disk === page.lastBenchDisk) return
        page.lastBenchDisk = root.installConfig.disk
        page.benchRunning = true
        page.benchGrade = ""
        page.benchMessage = ""
        backend.run_usb_benchmark(root.installConfig.disk)
    }
    property bool showVtoyCustomSize: false
    property bool showVtoyAdvanced: false

    property double portableAvailGiB: {
        var reserveBytes = (root.installConfig.installMode === "usb_ventoy" && root.installConfig.usbCopyIso)
            ? (4 * 1000 * 1000 * 1000)
            : (1 * 1000 * 1000 * 1000)
        if (root.installConfig.installMode === "usb_ventoy") {
            for (var i = 0; i < backend.usbDisks.length; i++) {
                if (backend.usbDisks[i].path === root.installConfig.disk) {
                    var usable = backend.usbDisks[i].sizeBytes * 0.99 - reserveBytes
                    return Math.max(0, Math.floor(usable / (1000 * 1000 * 1000)))
                }
            }
            return 0
        }
        if (root.installConfig.installMode === "vtoy_image") {
            for (var j = 0; j < backend.vtoyTargets.length; j++) {
                if (backend.vtoyTargets[j].mountPoint === root.installConfig.vtoyMount) {
                    var avail = backend.vtoyTargets[j].availBytes * 0.99 - reserveBytes
                    return Math.max(0, Math.floor(avail / (1000 * 1000 * 1000)))
                }
            }
            return 0
        }
        return 0
    }

    property bool vtoySizeValid: {
        var s = root.installConfig.vtoySizeGib
        if (s < 32) return false
        if (root.installConfig.installMode === "usb_ventoy" && root.installConfig.usbInstallSystem) {
            return portableAvailGiB >= 32 && s <= portableAvailGiB
        }
        if (root.installConfig.installMode === "vtoy_image") {
            return portableAvailGiB >= 32 && s <= portableAvailGiB
        }
        return true
    }

    Component.onCompleted: {
        backend.refresh_disks()
        backend.refresh_partitions()
        backend.refresh_vtoy_targets()
        syncDefaults()
    }

    Connections {
        target: backend
        function onDisksChanged() { syncDefaults() }
        function onUsbDisksChanged() { syncDefaults() }
        function onVtoyTargetsChanged() { syncDefaults() }
        function onPartitionsChanged() { syncDefaults() }
        function onUsbBenchmarkFinished(ok, readMbs, iops, grade, msg) {
            page.benchRunning = false
            page.benchGrade = grade
            page.benchMessage = msg
        }
    }

    property bool selectedDiskTooSmall: {
        for (var i = 0; i < backend.disks.length; i++) {
            if (backend.disks[i].path === root.installConfig.disk) {
                return !!backend.disks[i].tooSmall
            }
        }
        return false
    }

    property bool manualRootTooSmall: {
        for (var i = 0; i < backend.partitions.length; i++) {
            if (backend.partitions[i].path === root.installConfig.rootPart) {
                return !!backend.partitions[i].tooSmallForRoot
            }
        }
        return false
    }

    property bool manualConflict: {
        var e = root.installConfig.efiPart
        var r = root.installConfig.rootPart
        var h = root.installConfig.homePart
        if (e !== "" && r !== "" && e === r) return true
        if (h !== "" && (h === e || h === r)) return true
        return false
    }

    property bool canProceed: {
        if (root.installConfig.installMode === "usb_ventoy") {
            if (root.installConfig.usbInstallSystem) {
                return root.installConfig.disk !== ""
                    && page.vtoySizeValid
                    && page.benchGrade !== "red"
                    && !page.benchRunning
            }
            return root.installConfig.disk !== "" && !page.benchRunning
        }
        if (root.installConfig.installMode === "vtoy_image") {
            if (backend.desktopLauncherMode === "vhd") {
                return root.installConfig.disk !== "" || backend.disks.length > 0
            }
            return (root.installConfig.vtoyMount !== "" || root.installConfig.vtoyCustomDir !== "")
                && page.vtoySizeValid
        }
        if (root.installConfig.partitionMode === "manual") {
            return root.installConfig.efiPart !== ""
                && root.installConfig.rootPart !== ""
                && !manualConflict
                && !manualRootTooSmall
        }
        return root.installConfig.disk !== "" && !selectedDiskTooSmall
    }

    property var homeModel: {
        var list = [{ "path": "", "label": I18n.tr(I18n.lang, "manual_home_none") }]
        for (var i = 0; i < backend.partitions.length; i++) {
            list.push(backend.partitions[i])
        }
        return list
    }

    component M3CheckRow: Rectangle {
        id: chk
        property bool checked: false
        property string label: ""
        signal toggled()

        Layout.fillWidth: true
        implicitHeight: 36
        radius: M3Theme.radiusSmall
        color: chkMouse.containsMouse ? M3Theme.surfaceContainerHigh : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 10
            Rectangle {
                width: 18; height: 18; radius: 5
                color: chk.checked ? M3Theme.primary : "transparent"
                border.width: 2
                border.color: chk.checked ? M3Theme.primary : M3Theme.outline
                Text {
                    anchors.centerIn: parent
                    text: "✓"
                    visible: chk.checked
                    color: M3Theme.textOnPrimary
                    font.pixelSize: 12
                    font.bold: true
                }
            }
            Text {
                text: chk.label
                color: M3Theme.textOnSurfaceVariant
                font.family: M3Theme.uiFont
                font.pixelSize: 12
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: chkMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chk.toggled()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: I18n.tr(I18n.lang, "disk_title")
                color: M3Theme.textOnSurface
                font.family: M3Theme.uiFont
                font.pixelSize: 26
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            M3Button {
                visible: !page.isPortableMode && root.installConfig.partitionMode === "manual"
                text: I18n.tr(I18n.lang, "btn_part_mgr")
                filled: true
                tonal: true
                implicitHeight: 34
                onClicked: partMgrDlg.openWithDisk(root.installConfig.disk)
            }
            M3Button {
                text: I18n.tr(I18n.lang, "btn_rescan")
                filled: false
                tonal: true
                implicitHeight: 34
                onClicked: {
                    backend.refresh_disks()
                    backend.refresh_partitions()
                    backend.refresh_vtoy_targets()
                }
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: page.width - 12
                spacing: 12

                // 分區模式切換：整顆抹除 vs 手動指定分區（雙系統）
                RowLayout {
                    visible: !page.isPortableMode
                    Layout.fillWidth: true
                    spacing: 12
                    M3OptionCard {
                        title: I18n.tr(I18n.lang, "part_mode_erase")
                        subtitle: I18n.tr(I18n.lang, "part_mode_erase_desc")
                        selected: root.installConfig.partitionMode === "erase"
                        onClicked: root.installConfig.partitionMode = "erase"
                    }
                    M3OptionCard {
                        title: I18n.tr(I18n.lang, "part_mode_manual")
                        subtitle: I18n.tr(I18n.lang, "part_mode_manual_desc")
                        selected: root.installConfig.partitionMode === "manual"
                        onClicked: {
                            root.installConfig.partitionMode = "manual"
                            backend.refresh_partitions()
                        }
                    }
                }

                // 模式一：抹除整顆硬碟
                ColumnLayout {
                    visible: !page.isPortableMode && root.installConfig.partitionMode === "erase"
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: I18n.tr(I18n.lang, "disk_warn")
                        color: M3Theme.danger
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                    }

                    M3ComboBox {
                        id: diskBox
                        Layout.fillWidth: true
                        model: backend.disks
                        onActivated: function(idx) {
                            if (idx >= 0 && backend.disks[idx]) {
                                root.installConfig.disk = backend.disks[idx].path
                            }
                        }
                    }

                    Rectangle {
                        visible: page.selectedDiskTooSmall
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: M3Theme.radiusSmall
                        color: M3Theme.isDark ? "#33ff6b6b" : "#1adc2626"
                        border.width: 1
                        border.color: M3Theme.danger
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 12
                            text: I18n.tr(I18n.lang, "disk_too_small")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }

                // 模式二：手動分區（雙系統共存）
                ColumnLayout {
                    visible: !page.isPortableMode && root.installConfig.partitionMode === "manual"
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: I18n.tr(I18n.lang, "manual_efi_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    M3ComboBox {
                        id: efiBox
                        Layout.fillWidth: true
                        model: backend.partitions
                        onActivated: function(idx) {
                            if (idx >= 0 && backend.partitions[idx]) {
                                root.installConfig.efiPart = backend.partitions[idx].path
                            }
                        }
                    }
                    M3CheckRow {
                        checked: root.installConfig.formatEfi
                        label: I18n.tr(I18n.lang, "manual_efi_format")
                        onToggled: root.installConfig.formatEfi = !root.installConfig.formatEfi
                    }

                    Text {
                        text: I18n.tr(I18n.lang, "manual_root_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    M3ComboBox {
                        id: rootBox
                        Layout.fillWidth: true
                        model: backend.partitions
                        onActivated: function(idx) {
                            if (idx >= 0 && backend.partitions[idx]) {
                                root.installConfig.rootPart = backend.partitions[idx].path
                            }
                        }
                    }

                    Text {
                        text: I18n.tr(I18n.lang, "manual_home_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    M3ComboBox {
                        id: homeBox
                        Layout.fillWidth: true
                        model: page.homeModel
                        onActivated: function(idx) {
                            if (idx >= 0 && page.homeModel[idx]) {
                                root.installConfig.homePart = page.homeModel[idx].path
                                if (root.installConfig.homePart === "") {
                                    root.installConfig.formatHome = false
                                }
                            }
                        }
                    }
                    M3CheckRow {
                        visible: root.installConfig.homePart !== ""
                        checked: root.installConfig.formatHome
                        label: I18n.tr(I18n.lang, "manual_home_format")
                        onToggled: root.installConfig.formatHome = !root.installConfig.formatHome
                    }

                    Rectangle {
                        visible: page.manualConflict || page.manualRootTooSmall
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: M3Theme.radiusSmall
                        color: M3Theme.isDark ? "#33ff6b6b" : "#1adc2626"
                        border.width: 1
                        border.color: M3Theme.danger
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 12
                            text: page.manualConflict
                                ? I18n.tr(I18n.lang, "manual_conflict_err")
                                : I18n.tr(I18n.lang, "manual_root_small")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }

                // 模式三 / 四：Portable 隨身系統（usb_ventoy / vtoy_image）
                ColumnLayout {
                    visible: page.isPortableMode
                    Layout.fillWidth: true
                    spacing: 10

                    // usb_ventoy：選擇隨身碟 + 4K 測速
                    ColumnLayout {
                        visible: root.installConfig.installMode === "usb_ventoy"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: I18n.tr(I18n.lang, "usb_disk_label")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                        }
                        M3ComboBox {
                            id: usbBox
                            Layout.fillWidth: true
                            model: backend.usbDisks
                            onActivated: function(idx) {
                                if (idx >= 0 && backend.usbDisks[idx]) {
                                    var nextDisk = backend.usbDisks[idx].path
                                    root.installConfig.disk = nextDisk
                                    root.installConfig.vtoySizeGib = backend.usbDisks[idx].recommendedVtoyGiB
                                    page.maybeAutoBenchmark()
                                }
                            }
                        }
                        Text {
                            visible: backend.usbDisks.length === 0
                            text: I18n.tr(I18n.lang, "usb_no_disk")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                        }

                        M3CheckRow {
                            checked: root.installConfig.usbInstallSystem
                            label: I18n.tr(I18n.lang, "usb_opt_sys")
                            onToggled: root.installConfig.usbInstallSystem = !root.installConfig.usbInstallSystem
                        }
                        M3CheckRow {
                            checked: root.installConfig.usbCopyIso
                            label: I18n.tr(I18n.lang, "usb_opt_iso")
                            onToggled: root.installConfig.usbCopyIso = !root.installConfig.usbCopyIso
                        }

                        // 4K 測速面板（異步不卡死）
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: benchRow.implicitHeight + 20
                            radius: M3Theme.radiusMedium
                            color: page.benchGrade === "green" ? M3Theme.successContainer
                                 : (page.benchGrade === "red" || page.benchGrade === "error") ? M3Theme.dangerContainer
                                 : (page.benchGrade === "yellow" ? (M3Theme.isDark ? "#4a3800" : "#fef3c7") : M3Theme.surfaceContainerLow)
                            border.width: 1
                            border.color: page.benchGrade === "red" ? M3Theme.danger : M3Theme.outlineVariant

                            RowLayout {
                                id: benchRow
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12
                                BusyIndicator {
                                    visible: page.benchRunning
                                    running: page.benchRunning
                                    implicitWidth: 22; implicitHeight: 22
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: page.benchRunning ? I18n.tr(I18n.lang, "usb_bench_running")
                                        : (page.benchMessage !== "" ? page.benchMessage : I18n.tr(I18n.lang, "usb_bench_hint"))
                                    color: page.benchGrade === "green" ? M3Theme.textOnSuccessContainer
                                         : (page.benchGrade === "red" ? M3Theme.textOnDangerContainer : M3Theme.textOnSurface)
                                    font.family: M3Theme.uiFont
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                }
                                M3Button {
                                    text: I18n.tr(I18n.lang, "usb_bench_btn")
                                    filled: false
                                    tonal: true
                                    enabled: !page.benchRunning && root.installConfig.disk !== ""
                                    implicitHeight: 34
                                    implicitWidth: Math.max(150, implicitContentWidth + 24)
                                    onClicked: {
                                        page.benchRunning = true
                                        page.benchGrade = ""
                                        page.benchMessage = ""
                                        backend.run_usb_benchmark(root.installConfig.disk)
                                    }
                                }
                            }
                        }
                    }

                    // vtoy_image：選擇目標分區（桌面啟動器直通 .vhd.vtoy 時自動略過）
                    ColumnLayout {
                        visible: root.installConfig.installMode === "vtoy_image" && backend.desktopLauncherMode !== "vhd"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: I18n.tr(I18n.lang, "vtoy_target_label")
                            color: M3Theme.primary
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        M3ComboBox {
                            id: vtoyTargetBox
                            Layout.fillWidth: true
                            model: backend.vtoyTargets
                            onActivated: function(idx) {
                                if (idx >= 0 && backend.vtoyTargets[idx]) {
                                    root.installConfig.vtoyMount = backend.vtoyTargets[idx].mountPoint
                                    root.installConfig.vtoySizeGib = backend.vtoyTargets[idx].recommendedVtoyGiB
                                }
                            }
                        }
                        Text {
                            visible: backend.vtoyTargets.length === 0
                            text: I18n.tr(I18n.lang, "vtoy_no_target")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                        }
                    }

                    // .vhd.vtoy 大小選擇（僅在安裝隨身系統且非桌面啟動器預設好映像時顯示）
                    ColumnLayout {
                        visible: (root.installConfig.installMode !== "usb_ventoy" || root.installConfig.usbInstallSystem) && backend.desktopLauncherMode !== "vhd"
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: I18n.tr(I18n.lang, "vtoy_size_label") + " — " + root.installConfig.vtoySizeGib + " GB"
                            color: M3Theme.primary
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { gib: 2048, label: "2 TB" },
                                    { gib: 1024, label: "1 TB" },
                                    { gib: 512,  label: "512 GB" },
                                    { gib: 256,  label: "256 GB" },
                                    { gib: 128,  label: "128 GB" },
                                    { gib: 64,   label: "64 GB" },
                                    { gib: 32,   label: "32 GB" }
                                ]
                                delegate: M3Button {
                                    text: modelData.label
                                    filled: !page.showVtoyCustomSize && root.installConfig.vtoySizeGib === modelData.gib
                                    tonal: page.showVtoyCustomSize || root.installConfig.vtoySizeGib !== modelData.gib
                                    enabled: modelData.gib <= page.portableAvailGiB
                                    implicitHeight: 34
                                    implicitWidth: 78
                                    onClicked: {
                                        page.showVtoyCustomSize = false
                                        root.installConfig.vtoySizeGib = modelData.gib
                                    }
                                }
                            }
                            M3Button {
                                text: "MAX (" + page.portableAvailGiB + "G)"
                                filled: !page.showVtoyCustomSize && root.installConfig.vtoySizeGib === page.portableAvailGiB && [2048, 1024, 512, 256, 128, 64, 32].indexOf(page.portableAvailGiB) === -1
                                tonal: true
                                enabled: page.portableAvailGiB >= 32
                                implicitHeight: 34
                                implicitWidth: Math.max(94, implicitContentWidth + 22)
                                onClicked: {
                                    page.showVtoyCustomSize = false
                                    root.installConfig.vtoySizeGib = page.portableAvailGiB
                                }
                            }
                            M3Button {
                                text: I18n.tr(I18n.lang, "vtoy_custom_size")
                                filled: page.showVtoyCustomSize
                                tonal: !page.showVtoyCustomSize
                                implicitHeight: 34
                                implicitWidth: 88
                                onClicked: page.showVtoyCustomSize = !page.showVtoyCustomSize
                            }
                            M3TextField {
                                visible: page.showVtoyCustomSize
                                implicitWidth: 130
                                implicitHeight: 34
                                placeholderText: I18n.tr(I18n.lang, "vtoy_custom_ph")
                                text: String(root.installConfig.vtoySizeGib)
                                onTextEdited: {
                                    var v = parseInt(text)
                                    if (!isNaN(v)) root.installConfig.vtoySizeGib = v
                                }
                            }
                        }

                        Text {
                            visible: root.installConfig.vtoySizeGib >= 32 && root.installConfig.vtoySizeGib < 64
                            text: I18n.tr(I18n.lang, "vtoy_size_small_warn")
                            color: "#d97706"
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                        }
                        Text {
                            visible: !page.vtoySizeValid
                            text: I18n.tr(I18n.lang, "vtoy_size_too_small")
                            color: M3Theme.danger
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.bold: true
                        }
                    }

                    // 摺疊式進階設定（Ventoy 選單語言與自訂路徑）
                    M3Button {
                        text: (page.showVtoyAdvanced ? "▾ " : "▸ ") + I18n.tr(I18n.lang, "vtoy_adv_toggle")
                        filled: false
                        tonal: true
                        implicitHeight: 34
                        implicitWidth: Math.max(220, implicitContentWidth + 28)
                        onClicked: page.showVtoyAdvanced = !page.showVtoyAdvanced
                    }
                    Rectangle {
                        visible: page.showVtoyAdvanced
                        Layout.fillWidth: true
                        implicitHeight: advCol.implicitHeight + 20
                        radius: M3Theme.radiusMedium
                        color: M3Theme.surfaceContainerLow
                        border.color: M3Theme.outlineVariant
                        ColumnLayout {
                            id: advCol
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8
                            Text {
                                text: I18n.tr(I18n.lang, "vtoy_lang_label")
                                color: M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                            }
                            RowLayout {
                                spacing: 8
                                Repeater {
                                    model: ["zh_TW", "zh_CN", "en_US", "ja_JP", "ko_KR"]
                                    delegate: M3Button {
                                        text: modelData
                                        filled: (root.installConfig.vtoyLang || I18n.lang) === modelData
                                        tonal: (root.installConfig.vtoyLang || I18n.lang) !== modelData
                                        implicitHeight: 30
                                        implicitWidth: 74
                                        onClicked: root.installConfig.vtoyLang = modelData
                                    }
                                }
                            }
                            Text {
                                text: I18n.tr(I18n.lang, "vtoy_path_label")
                                color: M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                            }
                            M3TextField {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                placeholderText: "/ventoy/Images/System"
                                text: root.installConfig.vtoyCustomDir
                                onTextEdited: root.installConfig.vtoyCustomDir = text.trim()
                            }
                        }
                    }
                }

                // 檔案系統
                ColumnLayout {
                    visible: root.installConfig.installMode !== "usb_ventoy" || root.installConfig.usbInstallSystem
                    Layout.fillWidth: true
                    spacing: 12
                    Text { text: I18n.tr(I18n.lang, "fs_label"); color: M3Theme.primary; font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        M3OptionCard {
                            title: I18n.tr(I18n.lang, "fs_ext4_title")
                            subtitle: I18n.tr(I18n.lang, "fs_ext4_desc")
                            selected: root.installConfig.filesystem === "ext4"
                            onClicked: root.installConfig.filesystem = "ext4"
                        }
                        M3OptionCard {
                            title: I18n.tr(I18n.lang, "fs_btrfs_title")
                            subtitle: I18n.tr(I18n.lang, "fs_btrfs_desc")
                            selected: root.installConfig.filesystem === "btrfs"
                            onClicked: root.installConfig.filesystem = "btrfs"
                        }
                    }

                    // 引導程式（Portable / .vhd.vtoy 模式為相容 vtoyboot，鎖定使用 systemd-boot）
                    Text {
                        visible: root.installConfig.installMode !== "usb_ventoy" && root.installConfig.installMode !== "vtoy_image"
                        text: I18n.tr(I18n.lang, "boot_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    RowLayout {
                        visible: root.installConfig.installMode !== "usb_ventoy" && root.installConfig.installMode !== "vtoy_image"
                        Layout.fillWidth: true
                        spacing: 12
                        M3OptionCard {
                            title: "systemd-boot"
                            subtitle: I18n.tr(I18n.lang, "boot_sd_desc")
                            selected: root.installConfig.bootloader === "systemd-boot"
                            onClicked: root.installConfig.bootloader = "systemd-boot"
                        }
                        M3OptionCard {
                            title: "GRUB"
                            subtitle: I18n.tr(I18n.lang, "boot_grub_desc")
                            selected: root.installConfig.bootloader === "grub"
                            onClicked: root.installConfig.bootloader = "grub"
                        }
                        M3OptionCard {
                            title: "Limine"
                            subtitle: I18n.tr(I18n.lang, "boot_limine_desc")
                            selected: root.installConfig.bootloader === "limine"
                            onClicked: root.installConfig.bootloader = "limine"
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
                text: I18n.tr(I18n.lang, "btn_start_install")
                filled: true
                enabled: page.canProceed
                onClicked: {
                    backend.start_base_installation(root.getConfigJson())
                    if (root.installConfig.installMode === "usb_ventoy" && !root.installConfig.usbInstallSystem) {
                        root.navigateTo("InstallPage.qml")
                    } else if (root.installConfig.installMode === "oem") {
                        root.navigateTo("OptionalPage.qml")
                    } else {
                        root.navigateTo("LocalePage.qml")
                    }
                }
            }
        }
    }

    PartitionManagerDialog {
        id: partMgrDlg
        onClosed: {
            backend.refresh_partitions()
            page.syncDefaults()
        }
    }
}
