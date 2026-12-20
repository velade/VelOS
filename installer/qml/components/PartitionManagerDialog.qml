import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../i18n"

Rectangle {
    id: dlg
    parent: Overlay.overlay
    anchors.fill: parent
    visible: false
    opacity: 0.0
    z: 100
    radius: 18
    color: "#75000000"

    property bool _closing: false

    ParallelAnimation {
        id: openAnim
        NumberAnimation { target: dlg; property: "opacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
        NumberAnimation { target: dlgCard; property: "scale"; from: 0.94; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: closeAnim
        NumberAnimation { target: dlg; property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InCubic }
        NumberAnimation { target: dlgCard; property: "scale"; from: 1.0; to: 0.96; duration: 140; easing.type: Easing.InCubic }
        onStopped: {
            if (dlg._closing) {
                dlg._closing = false
                dlg.visible = false
                dlg.closed()
            }
        }
    }

    property string currentDisk: ""
    property var layoutData: ({ "ok": true, "table": "unknown", "sizeBytes": 0, "size": "0 B", "items": [] })
    property string statusMsg: ""
    property bool statusError: false
    property bool confirmGpt: false
    property int confirmDeleteNum: -1
    property int formatTargetNum: -1
    property string formatTargetPath: ""
    property string formatFs: "ext4"

    // 新增分區表單狀態
    property bool showCreateForm: false
    property double createStartBytes: 0
    property double createMaxEndBytes: 0
    property string createRole: "root"
    property string createFs: "ext4"
    property int createSizeMiB: 1000

    signal closed()

    function openWithDisk(diskPath) {
        statusMsg = ""
        statusError = false
        confirmGpt = false
        confirmDeleteNum = -1
        formatTargetNum = -1
        showCreateForm = false
        if (diskPath && diskPath !== "") {
            currentDisk = diskPath
        } else if (backend.disks.length > 0) {
            var idx = backend.recommendedDiskIndex
            currentDisk = backend.disks[idx >= 0 ? idx : 0].path
        }
        for (var i = 0; i < backend.disks.length; i++) {
            if (backend.disks[i].path === currentDisk) {
                diskSel.currentIndex = i
                break
            }
        }
        reloadLayout()
        _closing = false
        closeAnim.stop()
        visible = true
        openAnim.restart()
    }

    function reloadLayout() {
        if (!currentDisk) return
        layoutData = backend.get_disk_layout(currentDisk)
    }

    function fsColor(fs, isFree) {
        if (isFree) return M3Theme.surfaceContainerHigh
        var f = (fs || "").toLowerCase()
        if (f.indexOf("fat") >= 0) return "#d97706"
        if (f.indexOf("btrfs") >= 0) return "#0d9488"
        if (f.indexOf("ext") >= 0) return M3Theme.primary
        if (f.indexOf("swap") >= 0) return "#e11d48"
        if (f.indexOf("ntfs") >= 0) return "#7c3aed"
        return M3Theme.secondary
    }

    MouseArea { anchors.fill: parent } // 阻擋後方點擊

    Rectangle {
        id: dlgCard
        anchors.centerIn: parent
        transformOrigin: Item.Center
        width: Math.min(parent.width - 24, 880)
        height: Math.min(parent.height - 24, 620)
        radius: M3Theme.radiusXLarge
        color: M3Theme.surface
        border.width: 1
        border.color: M3Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 14

            // 頂部標題與磁碟選擇
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Text {
                    text: I18n.tr(I18n.lang, "pm_title")
                    color: M3Theme.textOnSurface
                    font.family: M3Theme.uiFont
                    font.pixelSize: 20
                    font.bold: true
                }
                Rectangle {
                    radius: 8
                    color: M3Theme.primaryContainer
                    implicitHeight: 26
                    implicitWidth: tblTxt.implicitWidth + 16
                    Text {
                        id: tblTxt
                        anchors.centerIn: parent
                        text: (dlg.layoutData.table || "unknown").toUpperCase() + " • " + (dlg.layoutData.size || "0 B")
                        color: M3Theme.textOnPrimaryContainer
                        font.family: M3Theme.monoFont
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
                Item { Layout.fillWidth: true }
                M3Button {
                    text: I18n.tr(I18n.lang, "btn_rescan")
                    filled: false
                    tonal: true
                    implicitHeight: 34
                    onClicked: {
                        backend.refresh_disks()
                        backend.refresh_partitions()
                        dlg.reloadLayout()
                    }
                }
                M3Button {
                    text: I18n.tr(I18n.lang, "pm_done")
                    filled: true
                    implicitHeight: 34
                    onClicked: {
                        if (dlg._closing) return
                        dlg._closing = true
                        openAnim.stop()
                        closeAnim.restart()
                    }
                }
            }

            // 磁碟下拉選單 + 新建 GPT 按鈕
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                M3ComboBox {
                    id: diskSel
                    Layout.fillWidth: true
                    model: backend.disks
                    onActivated: function(idx) {
                        if (idx >= 0 && backend.disks[idx]) {
                            dlg.currentDisk = backend.disks[idx].path
                            dlg.confirmGpt = false
                            dlg.confirmDeleteNum = -1
                            dlg.showCreateForm = false
                            dlg.reloadLayout()
                        }
                    }
                }
                M3Button {
                    text: dlg.confirmGpt ? I18n.tr(I18n.lang, "pm_confirm_gpt") : I18n.tr(I18n.lang, "pm_new_gpt")
                    filled: dlg.confirmGpt
                    tonal: !dlg.confirmGpt
                    implicitHeight: 46
                    onClicked: {
                        if (!dlg.confirmGpt) {
                            dlg.confirmGpt = true
                        } else {
                            dlg.confirmGpt = false
                            var res = backend.create_gpt_table(dlg.currentDisk)
                            dlg.statusError = !res.ok
                            dlg.statusMsg = res.ok ? I18n.tr(I18n.lang, "pm_gpt_ok") : res.error
                            dlg.reloadLayout()
                        }
                    }
                }
            }

            // 視覺化分區比例條
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: M3Theme.radiusMedium
                color: M3Theme.surfaceContainerLow
                border.width: 1
                border.color: M3Theme.outlineVariant
                clip: true

                Row {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 3
                    Repeater {
                        model: dlg.layoutData.items || []
                        delegate: Rectangle {
                            property double totalB: Math.max(1, dlg.layoutData.sizeBytes || 1)
                            property double ratio: Math.max(0.03, (modelData.sizeBytes || 0) / totalB)
                            width: Math.max(18, (parent.width - 3 * Math.max(0, (dlg.layoutData.items || []).length - 1)) * ratio)
                            height: parent.height
                            radius: 6
                            color: dlg.fsColor(modelData.fstype, modelData.isFree)
                            border.width: modelData.isFree ? 1 : 0
                            border.color: M3Theme.outlineVariant

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 8
                                text: modelData.isFree ? modelData.size : (modelData.path.replace("/dev/", "") + " " + modelData.size)
                                color: modelData.isFree ? M3Theme.textOnSurfaceVariant : "#ffffff"
                                font.family: M3Theme.monoFont
                                font.pixelSize: 10
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                visible: parent.width > 54
                            }
                        }
                    }
                }
            }

            // 分區與未配置空間清單
            ScrollView {
                id: partScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                ColumnLayout {
                    width: partScroll.availableWidth
                    spacing: 8

                    Repeater {
                        model: dlg.layoutData.items || []
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: rowCol.implicitHeight + 20
                            radius: M3Theme.radiusMedium
                            color: modelData.isFree ? M3Theme.surfaceContainerLow : M3Theme.surfaceContainer
                            border.width: 1
                            border.color: M3Theme.outlineVariant

                            ColumnLayout {
                                id: rowCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        width: 12; height: 12; radius: 4
                                        color: dlg.fsColor(modelData.fstype, modelData.isFree)
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 180
                                        spacing: 2
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.isFree
                                                ? (I18n.tr(I18n.lang, "pm_free_space") + " — " + modelData.size)
                                                : (modelData.path + " — " + modelData.size)
                                            color: M3Theme.textOnSurface
                                            font.family: M3Theme.uiFont
                                            font.pixelSize: 13
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            visible: !modelData.isFree
                                            text: "[" + modelData.fstype + "]" + (modelData.name ? "  " + modelData.name : "") + (modelData.flags ? "  (" + modelData.flags + ")" : "")
                                            color: M3Theme.textOnSurfaceVariant
                                            font.family: M3Theme.monoFont
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }

                                    // 未配置空間操作：新增分區
                                    M3Button {
                                        visible: modelData.isFree && dlg.layoutData.table !== "unknown"
                                        text: I18n.tr(I18n.lang, "pm_add_part")
                                        filled: true
                                        implicitHeight: 32
                                        onClicked: {
                                            dlg.createStartBytes = modelData.startBytes
                                            dlg.createMaxEndBytes = modelData.endBytes
                                            var maxMiB = Math.floor((modelData.endBytes - modelData.startBytes) / 1000000)
                                            dlg.createRole = maxMiB <= 2000 ? "efi" : "root"
                                            dlg.createFs = dlg.createRole === "efi" ? "fat32" : "ext4"
                                            dlg.createSizeMiB = dlg.createRole === "efi" ? Math.min(1000, maxMiB) : maxMiB
                                            dlg.showCreateForm = true
                                        }
                                    }

                                    // 現有分區快速掛載指派
                                    M3Button {
                                        visible: !modelData.isFree
                                        text: "/boot"
                                        filled: root.installConfig.efiPart === modelData.path
                                        tonal: root.installConfig.efiPart !== modelData.path
                                        implicitHeight: 30
                                        Layout.preferredWidth: 68
                                        onClicked: {
                                            root.installConfig.efiPart = modelData.path
                                            dlg.statusError = false
                                            dlg.statusMsg = modelData.path + " → /boot (EFI)"
                                        }
                                    }
                                    M3Button {
                                        visible: !modelData.isFree
                                        text: "/"
                                        filled: root.installConfig.rootPart === modelData.path
                                        tonal: root.installConfig.rootPart !== modelData.path
                                        implicitHeight: 30
                                        Layout.preferredWidth: 48
                                        onClicked: {
                                            root.installConfig.rootPart = modelData.path
                                            dlg.statusError = false
                                            dlg.statusMsg = modelData.path + " → /"
                                        }
                                    }
                                    M3Button {
                                        visible: !modelData.isFree
                                        text: "/home"
                                        filled: root.installConfig.homePart === modelData.path
                                        tonal: root.installConfig.homePart !== modelData.path
                                        implicitHeight: 30
                                        Layout.preferredWidth: 72
                                        onClicked: {
                                            root.installConfig.homePart = (root.installConfig.homePart === modelData.path) ? "" : modelData.path
                                            dlg.statusError = false
                                            dlg.statusMsg = root.installConfig.homePart ? (modelData.path + " → /home") : ""
                                        }
                                    }
                                    M3Button {
                                        visible: !modelData.isFree && !modelData.mounted
                                        text: I18n.tr(I18n.lang, "pm_format")
                                        filled: false
                                        tonal: true
                                        implicitHeight: 30
                                        Layout.preferredWidth: 74
                                        onClicked: {
                                            dlg.formatTargetNum = (dlg.formatTargetNum === modelData.number) ? -1 : modelData.number
                                            dlg.formatTargetPath = modelData.path
                                        }
                                    }
                                    M3Button {
                                        visible: !modelData.isFree && !modelData.mounted
                                        text: dlg.confirmDeleteNum === modelData.number ? I18n.tr(I18n.lang, "pm_confirm_del") : I18n.tr(I18n.lang, "pm_delete")
                                        filled: dlg.confirmDeleteNum === modelData.number
                                        tonal: dlg.confirmDeleteNum !== modelData.number
                                        implicitHeight: 30
                                        Layout.preferredWidth: 74
                                        onClicked: {
                                            if (dlg.confirmDeleteNum !== modelData.number) {
                                                dlg.confirmDeleteNum = modelData.number
                                            } else {
                                                dlg.confirmDeleteNum = -1
                                                var res = backend.delete_partition(dlg.currentDisk, modelData.number)
                                                dlg.statusError = !res.ok
                                                dlg.statusMsg = res.ok ? (modelData.path + " " + I18n.tr(I18n.lang, "pm_deleted")) : res.error
                                                dlg.reloadLayout()
                                            }
                                        }
                                    }
                                }

                                // 內嵌格式化選項列
                                RowLayout {
                                    visible: !modelData.isFree && dlg.formatTargetNum === modelData.number
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Text { text: I18n.tr(I18n.lang, "pm_fmt_as"); color: M3Theme.textOnSurfaceVariant; font.pixelSize: 12 }
                                    Repeater {
                                        model: ["ext4", "btrfs", "fat32", "linux-swap"]
                                        delegate: M3Button {
                                            text: modelData
                                            filled: dlg.formatFs === modelData
                                            tonal: dlg.formatFs !== modelData
                                            implicitHeight: 28
                                            implicitWidth: Math.max(64, implicitContentWidth + 24)
                                            onClicked: dlg.formatFs = modelData
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    M3Button {
                                        text: I18n.tr(I18n.lang, "pm_apply_fmt")
                                        filled: true
                                        implicitHeight: 28
                                        onClicked: {
                                            var res = backend.format_partition(dlg.formatTargetPath, dlg.formatFs)
                                            dlg.formatTargetNum = -1
                                            dlg.statusError = !res.ok
                                            dlg.statusMsg = res.ok ? (dlg.formatTargetPath + " → " + dlg.formatFs) : res.error
                                            dlg.reloadLayout()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 內嵌「新增分區」設定卡片
                    Rectangle {
                        visible: dlg.showCreateForm
                        Layout.fillWidth: true
                        implicitHeight: createCol.implicitHeight + 24
                        radius: M3Theme.radiusLarge
                        color: M3Theme.surfaceContainerHigh
                        border.width: 2
                        border.color: M3Theme.primary

                        ColumnLayout {
                            id: createCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: I18n.tr(I18n.lang, "pm_create_title")
                                color: M3Theme.primary
                                font.family: M3Theme.uiFont
                                font.pixelSize: 14
                                font.bold: true
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text { Layout.preferredWidth: 112; text: I18n.tr(I18n.lang, "pm_role"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 12 }
                                Repeater {
                                    model: [
                                        { id: "efi", label: "EFI (/boot)", fs: "fat32", defMiB: 1000 },
                                        { id: "root", label: "Root (/)", fs: "ext4", defMiB: 0 },
                                        { id: "home", label: "/home", fs: "ext4", defMiB: 0 },
                                        { id: "swap", label: "Swap", fs: "linux-swap", defMiB: 4000 }
                                    ]
                                    delegate: M3Button {
                                        text: modelData.label
                                        filled: dlg.createRole === modelData.id
                                        tonal: dlg.createRole !== modelData.id
                                        implicitHeight: 32
                                        Layout.preferredWidth: 114
                                        onClicked: {
                                            dlg.createRole = modelData.id
                                            dlg.createFs = modelData.fs
                                            var maxMiB = Math.floor((dlg.createMaxEndBytes - dlg.createStartBytes) / 1000000)
                                            if (modelData.defMiB > 0) dlg.createSizeMiB = Math.min(modelData.defMiB, maxMiB)
                                            else dlg.createSizeMiB = maxMiB
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text { Layout.preferredWidth: 112; text: I18n.tr(I18n.lang, "pm_fs"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 12 }
                                Repeater {
                                    model: ["ext4", "btrfs", "fat32", "linux-swap"]
                                    delegate: M3Button {
                                        text: modelData
                                        filled: dlg.createFs === modelData
                                        tonal: dlg.createFs !== modelData
                                        implicitHeight: 32
                                        Layout.preferredWidth: 114
                                        onClicked: dlg.createFs = modelData
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text { Layout.preferredWidth: 112; text: I18n.tr(I18n.lang, "pm_size_mib"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 12 }
                                M3TextField {
                                    Layout.preferredWidth: 140
                                    implicitHeight: 34
                                    text: String(dlg.createSizeMiB)
                                    onTextEdited: {
                                        var v = parseInt(text)
                                        var maxMiB = Math.floor((dlg.createMaxEndBytes - dlg.createStartBytes) / 1000000)
                                        if (!isNaN(v) && v > 0) dlg.createSizeMiB = Math.min(v, maxMiB)
                                    }
                                }
                                M3Button {
                                    text: "MAX"
                                    filled: false
                                    tonal: true
                                    implicitHeight: 34
                                    Layout.preferredWidth: 114
                                    onClicked: dlg.createSizeMiB = Math.floor((dlg.createMaxEndBytes - dlg.createStartBytes) / 1000000)
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text { Layout.preferredWidth: 112; text: I18n.tr(I18n.lang, "pm_reserve_mib"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 12 }
                                M3TextField {
                                    id: reserveField
                                    Layout.preferredWidth: 140
                                    implicitHeight: 34
                                    placeholderText: "10240"
                                    function applyReserve() {
                                        var maxMiB = Math.floor((dlg.createMaxEndBytes - dlg.createStartBytes) / 1000000)
                                        var resMiB = parseInt(reserveField.text)
                                        if (!isNaN(resMiB) && resMiB >= 0 && resMiB < maxMiB) {
                                            dlg.createSizeMiB = maxMiB - resMiB
                                        }
                                    }
                                    onAccepted: applyReserve()
                                }
                                M3Button {
                                    text: I18n.tr(I18n.lang, "pm_apply_reserve")
                                    filled: false
                                    tonal: true
                                    implicitHeight: 34
                                    Layout.preferredWidth: 114
                                    onClicked: reserveField.applyReserve()
                                }
                                Item { Layout.fillWidth: true }
                                M3Button {
                                    text: I18n.tr(I18n.lang, "pm_cancel")
                                    filled: false
                                    implicitHeight: 34
                                    implicitWidth: Math.max(76, implicitContentWidth + 28)
                                    onClicked: dlg.showCreateForm = false
                                }
                                M3Button {
                                    text: I18n.tr(I18n.lang, "pm_create_apply")
                                    filled: true
                                    implicitHeight: 34
                                    implicitWidth: Math.max(108, implicitContentWidth + 28)
                                    onClicked: {
                                        var endB = Math.min(dlg.createMaxEndBytes, dlg.createStartBytes + dlg.createSizeMiB * 1000000)
                                        var res = backend.create_partition(dlg.currentDisk, dlg.createStartBytes, endB, dlg.createRole, dlg.createFs)
                                        dlg.statusError = !res.ok
                                        dlg.statusMsg = res.ok ? (res.path + " " + I18n.tr(I18n.lang, "pm_created")) : res.error
                                        if (res.ok) {
                                            if (dlg.createRole === "efi") root.installConfig.efiPart = res.path
                                            else if (dlg.createRole === "root") root.installConfig.rootPart = res.path
                                            else if (dlg.createRole === "home") root.installConfig.homePart = res.path
                                            dlg.showCreateForm = false
                                        }
                                        dlg.reloadLayout()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 狀態列
            Text {
                visible: dlg.statusMsg !== ""
                Layout.fillWidth: true
                text: dlg.statusMsg
                color: dlg.statusError ? M3Theme.danger : M3Theme.primary
                font.family: M3Theme.uiFont
                font.pixelSize: 12
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }
}
