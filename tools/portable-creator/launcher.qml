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
    width: 780
    height: 570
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

    property string mode: "installer_usb" // "installer_usb" (default) | "usb_portable" | "vhd"
    property string isoPath: launcherBackend ? launcherBackend.defaultIso : ""
    property string selectedUsb: (launcherBackend && launcherBackend.usbDisks.length > 0) ? launcherBackend.usbDisks[0].path : ""
    property bool selectedUsbMounted: (launcherBackend && launcherBackend.usbDisks.length > 0) ? !!launcherBackend.usbDisks[0].mounted : false
    property string selectedUsbMountInfo: (launcherBackend && launcherBackend.usbDisks.length > 0) ? (launcherBackend.usbDisks[0].mountInfo || "") : ""
    property bool confirmUnmount: false
    property bool confirmTempQemu: false
    property string vhdDir: launcherBackend ? launcherBackend.defaultVhdDir : ""
    property int vhdSizeGib: launcherBackend ? launcherBackend.get_recommended_vhd_gib(vhdDir) : 256
    property int vhdAvailGib: launcherBackend ? launcherBackend.get_folder_avail_gib(vhdDir) : 0
    property bool busy: false
    property string statusMsg: ""
    property bool statusErr: false

    function syncUsbSelection() {
        if (!launcherBackend || launcherBackend.usbDisks.length === 0) {
            selectedUsb = ""
            selectedUsbMounted = false
            selectedUsbMountInfo = ""
            return
        }
        var idx = Math.max(0, usbBox.currentIndex)
        if (idx >= launcherBackend.usbDisks.length) idx = 0
        selectedUsb = launcherBackend.usbDisks[idx].path
        selectedUsbMounted = !!launcherBackend.usbDisks[idx].mounted
        selectedUsbMountInfo = launcherBackend.usbDisks[idx].mountInfo || ""
        confirmUnmount = false
    }

    Connections {
        target: launcherBackend
        function onUsbDisksChanged() { syncUsbSelection() }
        function onTaskStatus(isBusy, msg) {
            win.busy = isBusy
            win.statusErr = false
            win.statusMsg = msg
        }
        function onTaskFinished(ok, msg) {
            win.busy = false
            win.statusErr = !ok
            win.statusMsg = msg
        }
    }

    FileDialog {
        id: isoDialog
        title: I18n.tr(win.lang, "pt_iso_dlg")
        nameFilters: ["ISO Images (*.iso)"]
        onAccepted: {
            var p = selectedFile.toString().replace(/^file:\/\//, "")
            if (Qt.platform.os === "windows") p = p.replace(/^\/([A-Za-z]:)/, "$1")
            win.isoPath = p
        }
    }

    FolderDialog {
        id: folderDialog
        title: I18n.tr(win.lang, "pt_vhd_dlg")
        onAccepted: {
            var p = selectedFolder.toString().replace(/^file:\/\//, "")
            if (Qt.platform.os === "windows") p = p.replace(/^\/([A-Za-z]:)/, "$1")
            win.vhdDir = p
            win.vhdAvailGib = launcherBackend.get_folder_avail_gib(p)
            win.vhdSizeGib = launcherBackend.get_recommended_vhd_gib(p)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        clip: true
        color: M3Theme.bg

        Rectangle {
            width: 400; height: 400; radius: 200
            x: -90; y: -110
            color: M3Theme.isDark ? "#263b5ba9" : "#40b8c4ff"
        }
        Rectangle {
            width: 360; height: 360; radius: 180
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
                anchors.margins: 26
                spacing: 14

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

                // ISO 選擇
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        text: I18n.tr(win.lang, "pt_iso_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        M3TextField {
                            Layout.fillWidth: true
                            implicitHeight: 44
                            enabled: !win.busy
                            placeholderText: I18n.tr(win.lang, "pt_iso_ph")
                            text: win.isoPath
                            onTextEdited: win.isoPath = text
                        }
                        M3Button {
                            text: I18n.tr(win.lang, "pt_iso_btn")
                            filled: false
                            tonal: true
                            enabled: !win.busy
                            implicitHeight: 44
                            implicitWidth: 104
                            onClicked: isoDialog.open()
                        }
                    }
                }

                // 三種模式卡片（預設：製作 VelOS 安裝碟）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    M3OptionCard {
                        title: I18n.tr(win.lang, "pt_mode_usb_t")
                        subtitle: I18n.tr(win.lang, "pt_mode_usb_d")
                        selected: win.mode === "installer_usb"
                        enabled: !win.busy
                        onClicked: { win.mode = "installer_usb"; win.confirmUnmount = false; win.confirmTempQemu = false }
                    }
                    M3OptionCard {
                        title: I18n.tr(win.lang, "pt_mode_port_t")
                        subtitle: I18n.tr(win.lang, "pt_mode_port_d")
                        selected: win.mode === "usb_portable"
                        enabled: !win.busy
                        onClicked: { win.mode = "usb_portable"; win.confirmUnmount = false; win.confirmTempQemu = false }
                    }
                    M3OptionCard {
                        title: I18n.tr(win.lang, "pt_mode_vhd_t")
                        subtitle: I18n.tr(win.lang, "pt_mode_vhd_d")
                        selected: win.mode === "vhd"
                        enabled: !win.busy
                        onClicked: { win.mode = "vhd"; win.confirmUnmount = false; win.confirmTempQemu = false }
                    }
                }

                // USB 模式設定（installer_usb 與 usb_portable 共用）
                ColumnLayout {
                    visible: win.mode !== "vhd"
                    Layout.fillWidth: true
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: I18n.tr(win.lang, "pt_usb_label")
                            color: M3Theme.primary
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Item { Layout.fillWidth: true }
                        M3Button {
                            text: I18n.tr(win.lang, "btn_rescan")
                            filled: false
                            tonal: true
                            enabled: !win.busy
                            implicitHeight: 30
                            implicitWidth: 92
                            onClicked: launcherBackend.refresh_usb_disks()
                        }
                    }
                    M3ComboBox {
                        id: usbBox
                        Layout.fillWidth: true
                        enabled: !win.busy
                        model: launcherBackend ? launcherBackend.usbDisks : []
                        onActivated: function(idx) {
                            if (idx >= 0 && launcherBackend.usbDisks[idx]) {
                                win.selectedUsb = launcherBackend.usbDisks[idx].path
                                win.selectedUsbMounted = !!launcherBackend.usbDisks[idx].mounted
                                win.selectedUsbMountInfo = launcherBackend.usbDisks[idx].mountInfo || ""
                                win.confirmUnmount = false
                            }
                        }
                    }
                    Text {
                        visible: !launcherBackend || launcherBackend.usbDisks.length === 0
                        text: I18n.tr(win.lang, "usb_no_disk")
                        color: M3Theme.danger
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                    }
                    Rectangle {
                        visible: win.confirmUnmount
                        Layout.fillWidth: true
                        implicitHeight: 42
                        radius: M3Theme.radiusSmall
                        color: M3Theme.dangerContainer
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 12
                            text: I18n.tr(win.lang, "pt_unmount_warn").replace("%1", win.selectedUsbMountInfo)
                            color: M3Theme.textOnDangerContainer
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }

                // VHD 模式設定
                ColumnLayout {
                    visible: win.mode === "vhd"
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: I18n.tr(win.lang, "pt_vhd_label")
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        M3TextField {
                            Layout.fillWidth: true
                            implicitHeight: 44
                            enabled: !win.busy
                            text: win.vhdDir
                            onTextEdited: {
                                win.vhdDir = text
                                win.vhdAvailGib = launcherBackend.get_folder_avail_gib(text)
                            }
                        }
                        M3Button {
                            text: I18n.tr(win.lang, "pt_vhd_btn")
                            filled: false
                            tonal: true
                            enabled: !win.busy
                            implicitHeight: 44
                            implicitWidth: 108
                            onClicked: folderDialog.open()
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: I18n.tr(win.lang, "pt_vhd_size")
                            color: M3Theme.textOnSurfaceVariant
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                        }
                        Repeater {
                            model: [256, 128, 64, 32]
                            delegate: M3Button {
                                text: modelData + " GB"
                                filled: win.vhdSizeGib === modelData
                                tonal: win.vhdSizeGib !== modelData
                                enabled: !win.busy && (win.vhdAvailGib <= 0 || modelData <= win.vhdAvailGib)
                                implicitHeight: 32
                                implicitWidth: 78
                                onClicked: win.vhdSizeGib = modelData
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            visible: win.vhdSizeGib < 64
                            text: I18n.tr(win.lang, "pt_vhd_small")
                            color: "#d97706"
                            font.family: M3Theme.uiFont
                            font.pixelSize: 11
                        }
                    }
                }

                Rectangle {
                    visible: win.confirmTempQemu
                    Layout.fillWidth: true
                    implicitHeight: qemuAskRow.implicitHeight + 18
                    radius: M3Theme.radiusMedium
                    color: M3Theme.tertiaryContainer
                    border.width: 1
                    border.color: M3Theme.tertiary
                    RowLayout {
                        id: qemuAskRow
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10
                        Text {
                            Layout.fillWidth: true
                            text: I18n.tr(win.lang, "pt_qemu_ask")
                            color: M3Theme.textOnTertiaryContainer
                            font.family: M3Theme.uiFont
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                        M3Button {
                            text: I18n.tr(win.lang, "pt_abort")
                            filled: false
                            tonal: true
                            implicitHeight: 32
                            implicitWidth: 72
                            onClicked: win.confirmTempQemu = false
                        }
                        M3Button {
                            text: I18n.tr(win.lang, "pt_continue")
                            filled: true
                            implicitHeight: 32
                            implicitWidth: 80
                            onClicked: {
                                win.confirmTempQemu = false
                                win.busy = true
                                if (win.mode === "usb_portable") {
                                    launcherBackend.launch_usb_portable_mode(win.isoPath, win.selectedUsb)
                                } else {
                                    launcherBackend.launch_vhd_mode(win.isoPath, win.vhdDir, win.vhdSizeGib)
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    visible: win.statusMsg !== "" || win.busy
                    Layout.fillWidth: true
                    spacing: 10
                    BusyIndicator {
                        visible: win.busy
                        running: win.busy
                        implicitWidth: 20; implicitHeight: 20
                    }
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

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        visible: win.mode !== "installer_usb" && launcherBackend && !launcherBackend.hasHwAccel
                        text: I18n.tr(win.lang, "pt_no_accel")
                        color: "#d97706"
                        font.family: M3Theme.uiFont
                        font.pixelSize: 11
                    }
                    Item { Layout.fillWidth: true }
                    M3Button {
                        text: win.confirmUnmount ? I18n.tr(win.lang, "pt_btn_unmount") : (win.mode === "installer_usb" ? I18n.tr(win.lang, "pt_btn_make_usb") : I18n.tr(win.lang, "pt_btn_launch"))
                        filled: true
                        enabled: !win.busy && (win.mode === "vhd" ? (win.vhdDir !== "" && win.vhdSizeGib >= 32) : (win.selectedUsb !== ""))
                        implicitHeight: 46
                        implicitWidth: 220
                        onClicked: {
                            if (win.mode !== "vhd") {
                                if (win.selectedUsbMounted && !win.confirmUnmount) {
                                    win.confirmUnmount = true
                                    return
                                }
                                win.confirmUnmount = false
                                if (win.mode === "installer_usb") {
                                    win.busy = true
                                    launcherBackend.create_installer_usb(win.isoPath, win.selectedUsb)
                                } else {
                                    if (!launcherBackend.has_system_qemu()) {
                                        win.confirmTempQemu = true
                                        return
                                    }
                                    win.busy = true
                                    launcherBackend.launch_usb_portable_mode(win.isoPath, win.selectedUsb)
                                }
                            } else {
                                if (!launcherBackend.has_system_qemu()) {
                                    win.confirmTempQemu = true
                                    return
                                }
                                win.busy = true
                                launcherBackend.launch_vhd_mode(win.isoPath, win.vhdDir, win.vhdSizeGib)
                            }
                        }
                    }
                }
            }
        }
    }
}
