import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "installer/qml/theme"
import "installer/qml/components"
import "installer/qml/i18n"

ApplicationWindow {
    id: win
    visible: true
    width: 820
    height: 680
    title: I18n.tr(lang, "pt_title")
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint

    function detectDefaultLang() {
        var loc = (Qt.locale().name || "").toLowerCase()
        if (loc.indexOf("zh_tw") === 0 || loc.indexOf("zh_hk") === 0 || loc.indexOf("zh_mo") === 0 || loc.indexOf("zh_hant") === 0) return "zh_TW"
        if (loc.indexOf("zh") === 0) return "zh_CN"
        if (loc.indexOf("ja") === 0) return "ja_JP"
        if (loc.indexOf("ko") === 0) return "ko_KR"
        if (loc.indexOf("de") === 0) return "de_DE"
        if (loc.indexOf("fr") === 0) return "fr_FR"
        if (loc.indexOf("es") === 0) return "es_ES"
        if (loc.indexOf("ru") === 0) return "ru_RU"
        return "en_US"
    }

    property string lang: detectDefaultLang()
    readonly property var langList: [
        { code: "zh_TW", label: "繁體中文" },
        { code: "zh_CN", label: "简体中文" },
        { code: "en_US", label: "English" },
        { code: "ja_JP", label: "日本語" },
        { code: "ko_KR", label: "한국어" },
        { code: "de_DE", label: "Deutsch" },
        { code: "fr_FR", label: "Français" },
        { code: "es_ES", label: "Español" },
        { code: "ru_RU", label: "Русский" }
    ]

    property bool optInstallVelos: true
    property bool optPortableUsb: false
    property bool optVhdImage: false
    property bool optArchRescue: false

    readonly property bool needUsb: optInstallVelos || optPortableUsb || optArchRescue
    readonly property bool needQemu: optPortableUsb || optVhdImage
    readonly property bool hasAnyOpt: optInstallVelos || optPortableUsb || optVhdImage || optArchRescue

    property string selectedUsb: ""
    property bool hasVentoy: false
    property string ventoyInstalledVer: ""
    property bool ventoyHasUpdate: false
    property string ventoyLatestVer: ""
    property bool ventoyChecking: false

    property string vhdPath: launcherBackend ? launcherBackend.defaultVhdDir : ""
    property bool vhdIsExisting: launcherBackend ? launcherBackend.is_existing_vhd_file(vhdPath) : false
    property int vhdSizeGib: launcherBackend ? launcherBackend.get_recommended_vhd_gib(vhdPath) : 64
    property int vhdAvailGib: launcherBackend ? launcherBackend.get_folder_avail_gib(vhdPath) : 0

    property bool busy: false
    property real dlProgress: 0.0
    property string dlDetail: ""
    property string statusMsg: ""
    property bool statusErr: false

    // Confirmation / modal states
    property int fmtStep: 0              // 0 = none, 1 = first warning, 2 = second warning
    property bool showVentoyUpgrade: false
    property bool upgradeVentoyChoice: false
    property bool ventoyPrompted: false
    property bool confirmTempQemu: false
    property bool qemuConfirmed: false
    property bool showResultModal: false
    property bool resultOk: true
    property string resultMsg: ""
    readonly property bool modalOpen: fmtStep > 0 || showVentoyUpgrade || confirmTempQemu || showResultModal

    function refreshVhdInfo(p) {
        if (!launcherBackend) return
        vhdIsExisting = launcherBackend.is_existing_vhd_file(p)
        vhdAvailGib = launcherBackend.get_folder_avail_gib(p)
        if (!vhdIsExisting) {
            vhdSizeGib = launcherBackend.get_recommended_vhd_gib(p)
        }
    }

    function syncUsbSelection() {
        if (!launcherBackend || launcherBackend.usbDisks.length === 0) {
            selectedUsb = ""
            hasVentoy = false
            ventoyInstalledVer = ""
            ventoyHasUpdate = false
            ventoyLatestVer = ""
            return
        }
        var idx = Math.max(0, usbBox.currentIndex)
        if (idx >= launcherBackend.usbDisks.length) idx = 0
        var newPath = launcherBackend.usbDisks[idx].path
        selectedUsb = newPath
        ventoyPrompted = false
        upgradeVentoyChoice = false
        fmtStep = 0
        if (newPath !== "") {
            ventoyChecking = true
            launcherBackend.inspect_usb_ventoy(newPath)
        }
    }

    function proceedWorkflow() {
        if (win.needUsb && !win.hasVentoy && win.fmtStep === 0) {
            win.fmtStep = 1
            return
        }
        if (win.needUsb && win.hasVentoy && win.ventoyHasUpdate && !win.ventoyPrompted) {
            win.showVentoyUpgrade = true
            return
        }
        if (win.needQemu && launcherBackend && !launcherBackend.has_system_qemu() && !win.qemuConfirmed) {
            win.confirmTempQemu = true
            return
        }
        win.busy = true
        win.dlProgress = 0.0
        win.dlDetail = ""
        win.statusErr = false
        launcherBackend.run_workflow(
            win.selectedUsb,
            win.optInstallVelos,
            win.optPortableUsb,
            win.optVhdImage,
            win.optArchRescue,
            win.vhdPath,
            win.vhdSizeGib,
            win.lang,
            win.upgradeVentoyChoice
        )
    }

    Component.onCompleted: syncUsbSelection()

    Connections {
        target: launcherBackend
        function onUsbDisksChanged() { syncUsbSelection() }
        function onVentoyCheckResult(hasV, instVer, hasUpd, latVer) {
            win.ventoyChecking = false
            win.hasVentoy = hasV
            win.ventoyInstalledVer = instVer
            win.ventoyHasUpdate = hasUpd
            win.ventoyLatestVer = latVer
        }
        function onDownloadProgress(frac, detail) {
            win.dlProgress = frac
            win.dlDetail = detail
        }
        function onTaskStatus(isBusy, msg) {
            win.busy = isBusy
            win.statusErr = false
            win.statusMsg = msg
        }
        function onTaskFinished(ok, msg) {
            win.busy = false
            win.statusErr = !ok
            win.statusMsg = msg
            win.fmtStep = 0
            win.ventoyPrompted = false
            win.qemuConfirmed = false
            win.resultOk = ok
            win.resultMsg = msg
            win.showResultModal = true
            if (ok && win.selectedUsb !== "") {
                win.ventoyChecking = true
                launcherBackend.inspect_usb_ventoy(win.selectedUsb)
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: I18n.tr(win.lang, "pt_vhd_dlg")
        onAccepted: {
            var p = selectedFolder.toString().replace(/^file:\/\//, "")
            if (Qt.platform.os === "windows") p = p.replace(/^\/([A-Za-z]:)/, "$1")
            win.vhdPath = p
            win.refreshVhdInfo(p)
        }
    }

    FileDialog {
        id: vhdFileDialog
        title: I18n.tr(win.lang, "pt_vhd_file_btn")
        nameFilters: ["Ventoy VHD (*.vhd.vtoy *.vhd)"]
        onAccepted: {
            var p = selectedFile.toString().replace(/^file:\/\//, "")
            if (Qt.platform.os === "windows") p = p.replace(/^\/([A-Za-z]:)/, "$1")
            win.vhdPath = p
            win.refreshVhdInfo(p)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        clip: true
        color: M3Theme.bg

        Rectangle {
            width: 420; height: 420; radius: 210
            x: -90; y: -110
            color: M3Theme.isDark ? "#263b5ba9" : "#40b8c4ff"
        }
        Rectangle {
            width: 380; height: 380; radius: 190
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.rightMargin: -80; anchors.bottomMargin: -90
            color: M3Theme.isDark ? "#1f6750a4" : "#33d0bcff"
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 20
            radius: M3Theme.radiusXLarge
            color: M3Theme.surfaceContainer
            border.width: 1
            border.color: M3Theme.outlineVariant

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 12

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    DragHandler { onActiveChanged: if (active) win.startSystemMove() }

                    Image {
                        width: 36; height: 36
                        source: Qt.resolvedUrl("installer/qml/assets/logo.svg")
                        sourceSize: Qt.size(72, 72)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: I18n.tr(win.lang, "pt_title")
                            color: M3Theme.textOnSurface
                            font.family: M3Theme.uiFont
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: I18n.tr(win.lang, "pt_subtitle")
                            color: M3Theme.textOnSurfaceVariant
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                    M3ComboBox {
                        id: langBox
                        implicitWidth: 128
                        implicitHeight: 34
                        enabled: !win.busy
                        model: win.langList
                        currentIndex: {
                            for (var i = 0; i < win.langList.length; i++) {
                                if (win.langList[i].code === win.lang) return i
                            }
                            return 0
                        }
                        onActivated: function(idx) {
                            if (idx >= 0 && win.langList[idx]) {
                                win.lang = win.langList[idx].code
                            }
                        }
                    }
                    M3Button {
                        text: "✕"
                        filled: false
                        tonal: true
                        enabled: !win.busy
                        implicitHeight: 34
                        implicitWidth: 40
                        onClicked: win.close()
                    }
                }

                // Multi-select Options (2x2 Grid)
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 10
                    columnSpacing: 10
                    enabled: !win.busy

                    M3OptionCard {
                        Layout.fillWidth: true
                        title: I18n.tr(win.lang, "pt_opt_velos_t")
                        subtitle: I18n.tr(win.lang, "pt_opt_velos_d")
                        selected: win.optInstallVelos
                        onClicked: win.optInstallVelos = !win.optInstallVelos
                    }
                    M3OptionCard {
                        Layout.fillWidth: true
                        title: I18n.tr(win.lang, "pt_opt_port_t")
                        subtitle: I18n.tr(win.lang, "pt_opt_port_d")
                        selected: win.optPortableUsb
                        onClicked: win.optPortableUsb = !win.optPortableUsb
                    }
                    M3OptionCard {
                        Layout.fillWidth: true
                        title: I18n.tr(win.lang, "pt_opt_vhd_t")
                        subtitle: I18n.tr(win.lang, "pt_opt_vhd_d")
                        selected: win.optVhdImage
                        onClicked: win.optVhdImage = !win.optVhdImage
                    }
                    M3OptionCard {
                        Layout.fillWidth: true
                        title: I18n.tr(win.lang, "pt_opt_arch_t")
                        subtitle: I18n.tr(win.lang, "pt_opt_arch_d")
                        selected: win.optArchRescue
                        onClicked: win.optArchRescue = !win.optArchRescue
                    }
                }

                // USB Picker (shown when any USB option is checked)
                Rectangle {
                    visible: win.needUsb
                    Layout.fillWidth: true
                    radius: M3Theme.radiusLarge
                    color: M3Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: M3Theme.outlineVariant
                    implicitHeight: usbCol.implicitHeight + 20

                    ColumnLayout {
                        id: usbCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            M3ComboBox {
                                id: usbBox
                                Layout.fillWidth: true
                                enabled: !win.busy
                                model: launcherBackend ? launcherBackend.usbDisks : []
                                onActivated: win.syncUsbSelection()
                            }
                            M3Button {
                                text: I18n.tr(win.lang, "pt_usb_refresh")
                                filled: false
                                tonal: true
                                enabled: !win.busy
                                implicitHeight: 40
                                implicitWidth: 104
                                onClicked: {
                                    launcherBackend.refresh_usb_disks()
                                    win.syncUsbSelection()
                                }
                            }
                        }

                        RowLayout {
                            visible: win.selectedUsb !== ""
                            Layout.fillWidth: true
                            spacing: 8
                            Rectangle {
                                width: 8; height: 8; radius: 4
                                color: win.ventoyChecking ? M3Theme.textOnSurfaceVariant : (win.hasVentoy ? "#22c55e" : "#f59e0b")
                            }
                            Text {
                                Layout.fillWidth: true
                                text: {
                                    if (win.ventoyChecking) return "..."
                                    if (win.hasVentoy) {
                                        var vStr = win.ventoyInstalledVer !== "" ? (" v" + win.ventoyInstalledVer) : ""
                                        var updStr = win.ventoyHasUpdate ? (" → v" + win.ventoyLatestVer) : ""
                                        return I18n.tr(win.lang, "pt_ventoy_detected") + vStr + updStr
                                    }
                                    return I18n.tr(win.lang, "pt_ventoy_new")
                                }
                                color: win.hasVentoy ? "#16a34a" : "#d97706"
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                // VHD Path & Size (shown when optVhdImage is checked)
                Rectangle {
                    visible: win.optVhdImage
                    Layout.fillWidth: true
                    radius: M3Theme.radiusLarge
                    color: M3Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: M3Theme.outlineVariant
                    implicitHeight: vhdCol.implicitHeight + 20

                    ColumnLayout {
                        id: vhdCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            M3TextField {
                                Layout.fillWidth: true
                                enabled: !win.busy
                                placeholderText: I18n.tr(win.lang, "pt_vhd_label")
                                text: win.vhdPath
                                onTextChanged: {
                                    win.vhdPath = text
                                    win.refreshVhdInfo(text)
                                }
                            }
                            M3Button {
                                text: I18n.tr(win.lang, "pt_vhd_btn")
                                filled: false
                                tonal: true
                                enabled: !win.busy
                                implicitHeight: 40
                                implicitWidth: 100
                                onClicked: folderDialog.open()
                            }
                            M3Button {
                                text: I18n.tr(win.lang, "pt_vhd_file_btn")
                                filled: false
                                tonal: true
                                enabled: !win.busy
                                implicitHeight: 40
                                implicitWidth: 128
                                onClicked: vhdFileDialog.open()
                            }
                        }

                        Text {
                            visible: win.vhdIsExisting
                            Layout.fillWidth: true
                            text: I18n.tr(win.lang, "pt_vhd_existing")
                            color: M3Theme.primary
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }

                        RowLayout {
                            visible: !win.vhdIsExisting
                            Layout.fillWidth: true
                            spacing: 10
                            Text {
                                text: I18n.tr(win.lang, "pt_vhd_size")
                                color: M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                            }
                            Repeater {
                                model: [32, 64, 128, 256]
                                M3Button {
                                    required property int modelData
                                    property bool fits: win.vhdAvailGib === 0 || modelData <= win.vhdAvailGib
                                    text: modelData + " GB"
                                    filled: win.vhdSizeGib === modelData
                                    tonal: win.vhdSizeGib !== modelData
                                    enabled: !win.busy && fits
                                    implicitHeight: 32
                                    implicitWidth: 74
                                    onClicked: win.vhdSizeGib = modelData
                                }
                            }
                            Text {
                                visible: win.vhdAvailGib > 0
                                text: I18n.tr(win.lang, "pt_avail_prefix") + win.vhdAvailGib + " GB"
                                color: M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 11
                            }
                        }
                    }
                }

                // Download Progress Bar + Cancel Button
                Rectangle {
                    visible: win.busy
                    Layout.fillWidth: true
                    radius: M3Theme.radiusLarge
                    color: M3Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: M3Theme.outlineVariant
                    implicitHeight: progCol.implicitHeight + 18

                    ColumnLayout {
                        id: progCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Text {
                                Layout.fillWidth: true
                                text: win.dlDetail !== "" ? win.dlDetail : win.statusMsg
                                color: M3Theme.textOnSurface
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            M3Button {
                                text: I18n.tr(win.lang, "pt_btn_cancel")
                                filled: false
                                tonal: true
                                implicitHeight: 28
                                implicitWidth: 72
                                onClicked: launcherBackend.cancel_task()
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 6
                            radius: 3
                            color: M3Theme.outlineVariant
                            clip: true
                            Rectangle {
                                width: Math.max(8, parent.width * Math.max(0.0, Math.min(1.0, win.dlProgress)))
                                height: parent.height
                                radius: 3
                                color: M3Theme.primary
                                Behavior on width { NumberAnimation { duration: 120 } }
                            }
                        }
                    }
                }

                // Status message
                RowLayout {
                    visible: win.statusMsg !== ""
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        Layout.fillWidth: true
                        text: win.statusMsg
                        color: win.statusErr ? M3Theme.danger : M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }

                Item { Layout.fillHeight: true }

                // Footer
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        visible: win.needQemu && launcherBackend && !launcherBackend.hasHwAccel
                        text: I18n.tr(win.lang, "pt_no_accel")
                        color: "#d97706"
                        font.family: M3Theme.uiFont
                        font.pixelSize: 11
                    }
                    Item { Layout.fillWidth: true }
                    M3Button {
                        text: I18n.tr(win.lang, "pt_btn_start")
                        filled: true
                        enabled: !win.busy && win.hasAnyOpt && (!win.needUsb || win.selectedUsb !== "") && (!win.optVhdImage || win.vhdPath.trim() !== "")
                        implicitHeight: 46
                        implicitWidth: 200
                        onClicked: win.proceedWorkflow()
                    }
                }
            }
        }

        // Modal Overlay: Two-step Format Confirmation / Ventoy Upgrade / Temp QEMU / Result
        Rectangle {
            id: modalOverlay
            opacity: win.modalOpen ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: win.modalOpen
            anchors.fill: parent
            radius: 20
            color: "#80000000"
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
                implicitHeight: modalCol.implicitHeight + 40
                scale: win.modalOpen ? 1.0 : 0.92
                transformOrigin: Item.Center

                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    id: modalCol
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 14

                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (win.fmtStep === 1) return I18n.tr(win.lang, "pt_fmt_warn1_t")
                            if (win.fmtStep === 2) return I18n.tr(win.lang, "pt_fmt_warn2_t")
                            if (win.showVentoyUpgrade) return I18n.tr(win.lang, "pt_vtoy_upd_t")
                            if (win.showResultModal) return I18n.tr(win.lang, "pt_title")
                            return I18n.tr(win.lang, "pt_title")
                        }
                        color: (win.fmtStep > 0 || (win.showResultModal && !win.resultOk)) ? M3Theme.danger : (win.showResultModal ? "#16a34a" : M3Theme.textOnSurface)
                        font.family: M3Theme.uiFont
                        font.pixelSize: 17
                        font.bold: true
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (win.fmtStep === 1) return I18n.tr(win.lang, "pt_fmt_warn1_d").arg(win.selectedUsb)
                            if (win.fmtStep === 2) return I18n.tr(win.lang, "pt_fmt_warn2_d").arg(win.selectedUsb)
                            if (win.showVentoyUpgrade) return I18n.tr(win.lang, "pt_vtoy_upd_d") + "\n(v" + win.ventoyInstalledVer + " → v" + win.ventoyLatestVer + ")"
                            if (win.showResultModal) return win.resultMsg
                            return I18n.tr(win.lang, "pt_qemu_ask")
                        }
                        color: M3Theme.textOnSurfaceVariant
                        font.family: M3Theme.uiFont
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        M3Button {
                            visible: !win.showResultModal
                            text: {
                                if (win.showVentoyUpgrade) return I18n.tr(win.lang, "pt_vtoy_upd_skip")
                                return I18n.tr(win.lang, "pt_abort")
                            }
                            filled: false
                            tonal: true
                            implicitHeight: 38
                            implicitWidth: 110
                            onClicked: {
                                if (win.fmtStep > 0) {
                                    win.fmtStep = 0
                                } else if (win.showVentoyUpgrade) {
                                    win.showVentoyUpgrade = false
                                    win.upgradeVentoyChoice = false
                                    win.ventoyPrompted = true
                                    win.proceedWorkflow()
                                } else if (win.confirmTempQemu) {
                                    win.confirmTempQemu = false
                                }
                            }
                        }
                        M3Button {
                            text: {
                                if (win.showVentoyUpgrade) return I18n.tr(win.lang, "pt_vtoy_upd_yes")
                                return I18n.tr(win.lang, "pt_continue")
                            }
                            filled: true
                            implicitHeight: 38
                            implicitWidth: 120
                            onClicked: {
                                if (win.showResultModal) {
                                    win.showResultModal = false
                                } else if (win.fmtStep === 1) {
                                    win.fmtStep = 2
                                } else if (win.fmtStep === 2) {
                                    win.fmtStep = 0
                                    // Format confirmed twice; proceed past format check
                                    win.hasVentoy = false
                                    if (win.needQemu && launcherBackend && !launcherBackend.has_system_qemu() && !win.qemuConfirmed) {
                                        win.confirmTempQemu = true
                                    } else {
                                        win.busy = true
                                        win.dlProgress = 0.0
                                        win.dlDetail = ""
                                        win.statusErr = false
                                        launcherBackend.run_workflow(
                                            win.selectedUsb, win.optInstallVelos, win.optPortableUsb,
                                            win.optVhdImage, win.optArchRescue, win.vhdPath,
                                            win.vhdSizeGib, win.lang, false
                                        )
                                    }
                                } else if (win.showVentoyUpgrade) {
                                    win.showVentoyUpgrade = false
                                    win.upgradeVentoyChoice = true
                                    win.ventoyPrompted = true
                                    win.proceedWorkflow()
                                } else if (win.confirmTempQemu) {
                                    win.confirmTempQemu = false
                                    win.qemuConfirmed = true
                                    win.proceedWorkflow()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
