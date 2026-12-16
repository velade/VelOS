import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    signal closed()

    readonly property string ctlScript: Quickshell.env("HOME") + "/.config/niri/scripts/vel_loader_cfg_ctl.py"

    property bool windowReady: false
    property bool busy: false
    property bool dirty: false
    property string bannerText: ""
    property bool bannerIsError: false

    property int selectedStepIndex: 0
    property int stepsRevision: 0
    property int tasksRevision: 0

    property int defaultTimeoutMs: 30000
    property bool closeUnexpectedWindows: true
    property string splashQml: ""
    property var stepsData: []
    property var localScripts: []
    property string rootDir: "/usr/local/libexec/vel-loader"

    // Material You 色票（啟動時會由 dms-colors.json 覆寫）
    property var theme: ({
        mode: "light",
        background: "#fff8f5",
        surface: "#fff8f5",
        surface_container_lowest: "#ffffff",
        surface_container_low: "#fff1e9",
        surface_container: "#fdeadf",
        surface_container_high: "#f8e5d8",
        surface_container_highest: "#f4ded1",
        surface_variant: "#f4ded1",
        primary: "#865328",
        on_primary: "#fff7f4",
        primary_container: "#ffbb86",
        on_primary_container: "#63370d",
        secondary: "#755945",
        on_secondary: "#fff7f4",
        secondary_container: "#ffdcc3",
        on_secondary_container: "#664c38",
        tertiary: "#666029",
        tertiary_container: "#fff6af",
        on_tertiary_container: "#635d26",
        on_surface: "#3d3027",
        on_surface_variant: "#6b5c51",
        outline: "#88776c",
        outline_variant: "#c2aea2",
        error: "#a73b21",
        on_error: "#fff7f6",
        error_container: "#fd795a",
        on_error_container: "#6e1400"
    })

    function applyBackendResponse(res, keepDirtyOnError) {
        if (!res || !res.ok) {
            root.bannerIsError = true;
            root.bannerText = (res && res.error) ? res.error : "操作失敗";
            if (!keepDirtyOnError)
                root.dirty = false;
            return;
        }
        if (res.theme)
            root.theme = res.theme;
        if (res.root_dir)
            root.rootDir = res.root_dir;
        root.defaultTimeoutMs = res.default_timeout_ms !== undefined ? res.default_timeout_ms : 30000;
        root.closeUnexpectedWindows = res.close_unexpected_windows !== undefined ? res.close_unexpected_windows : true;
        root.splashQml = res.splash_qml || "";
        root.localScripts = res.local_scripts || [];
        root.stepsData = res.steps || [];
        if (root.selectedStepIndex >= root.stepsData.length)
            root.selectedStepIndex = Math.max(0, root.stepsData.length - 1);
        root.stepsRevision += 1;
        root.tasksRevision += 1;
        root.dirty = false;
        if (res.message) {
            root.bannerIsError = false;
            root.bannerText = res.message;
        }
    }

    function reloadState() {
        if (root.busy)
            return;
        root.busy = true;
        ctlProc.mode = "state";
        ctlProc.outBuf = "";
        ctlProc.errBuf = "";
        ctlProc.command = ["python3", root.ctlScript, "state"];
        ctlProc.running = true;
    }

    function saveAll() {
        if (root.busy)
            return;
        const payload = {
            default_timeout_ms: Math.max(1000, parseInt(root.defaultTimeoutMs) || 30000),
            close_unexpected_windows: root.closeUnexpectedWindows,
            splash_qml: root.splashQml,
            steps: root.stepsData
        };
        root.busy = true;
        root.bannerText = "";
        ctlProc.mode = "save";
        ctlProc.outBuf = "";
        ctlProc.errBuf = "";
        ctlProc.command = ["python3", root.ctlScript, "save", JSON.stringify(payload)];
        ctlProc.running = true;
    }

    function updateRootScript(localPath, scriptName) {
        if (root.busy)
            return;
        root.busy = true;
        root.bannerText = "";
        ctlProc.mode = "update";
        ctlProc.outBuf = "";
        ctlProc.errBuf = "";
        ctlProc.command = ["python3", root.ctlScript, "update-script", localPath || "", scriptName || ""];
        ctlProc.running = true;
    }

    function browseAndImportScript(targetTaskIndex) {
        if (root.busy)
            return;
        root.busy = true;
        root.bannerText = "";
        importProc.targetTaskIndex = targetTaskIndex;
        importProc.outBuf = "";
        importProc.errBuf = "";
        importProc.command = ["python3", root.ctlScript, "import-script"];
        importProc.running = true;
    }

    function currentStep() {
        if (root.selectedStepIndex >= 0 && root.selectedStepIndex < root.stepsData.length)
            return root.stepsData[root.selectedStepIndex];
        return null;
    }

    function addStep() {
        const list = root.stepsData.slice();
        list.push({
            name: "新步驟 " + (list.length + 1),
            enabled: true,
            single_style: false,
            tasks: []
        });
        root.stepsData = list;
        root.selectedStepIndex = list.length - 1;
        root.stepsRevision += 1;
        root.tasksRevision += 1;
        root.dirty = true;
    }

    function moveStep(idx, delta) {
        const target = idx + delta;
        if (idx < 0 || target < 0 || idx >= root.stepsData.length || target >= root.stepsData.length)
            return;
        const list = root.stepsData.slice();
        const tmp = list[idx];
        list[idx] = list[target];
        list[target] = tmp;
        root.stepsData = list;
        if (root.selectedStepIndex === idx)
            root.selectedStepIndex = target;
        else if (root.selectedStepIndex === target)
            root.selectedStepIndex = idx;
        root.stepsRevision += 1;
        root.tasksRevision += 1;
        root.dirty = true;
    }

    function deleteStep(idx) {
        if (idx < 0 || idx >= root.stepsData.length)
            return;
        const list = root.stepsData.slice();
        list.splice(idx, 1);
        root.stepsData = list;
        if (root.selectedStepIndex >= list.length)
            root.selectedStepIndex = Math.max(0, list.length - 1);
        root.stepsRevision += 1;
        root.tasksRevision += 1;
        root.dirty = true;
    }

    function addTask(presetScript) {
        const step = currentStep();
        if (!step)
            return;
        const name = presetScript ? presetScript.name.replace(/\.(sh|py)$/i, "") : ("task-" + (step.tasks.length + 1));
        const cmdText = presetScript ? presetScript.path : "";
        const sourcePath = presetScript ? presetScript.path : "";
        const scriptName = presetScript ? presetScript.name : "";
        const rootExists = presetScript ? !!presetScript.root_exists : false;
        step.tasks.push({
            name: name,
            enabled: true,
            command_text: cmdText,
            wait: "exit",
            silent: false,
            layers_text: "",
            timeout_ms: "",
            kill_mode: "auto",
            match_text: "",
            run_as_root: false,
            source_script: sourcePath,
            script_name: scriptName,
            root_path: scriptName ? (root.rootDir + "/" + scriptName) : "",
            root_exists: rootExists,
            local_exists: !!presetScript,
            needs_update: false,
            can_register_root: !!presetScript
        });
        root.tasksRevision += 1;
        root.stepsRevision += 1;
        root.dirty = true;
    }

    function moveTask(tIdx, delta) {
        const step = currentStep();
        if (!step)
            return;
        const target = tIdx + delta;
        if (tIdx < 0 || target < 0 || tIdx >= step.tasks.length || target >= step.tasks.length)
            return;
        const tmp = step.tasks[tIdx];
        step.tasks[tIdx] = step.tasks[target];
        step.tasks[target] = tmp;
        root.tasksRevision += 1;
        root.dirty = true;
    }

    function deleteTask(tIdx) {
        const step = currentStep();
        if (!step || tIdx < 0 || tIdx >= step.tasks.length)
            return;
        step.tasks.splice(tIdx, 1);
        root.tasksRevision += 1;
        root.stepsRevision += 1;
        root.dirty = true;
    }

    function inferScriptForCommand(taskObj, cmdText) {
        const trimmed = (cmdText || "").trim();
        if (!trimmed) {
            taskObj.can_register_root = false;
            return;
        }
        const firstTok = trimmed.split(/\s+/)[0].replace(/^['"]|['"]$/g, "");
        if (firstTok.indexOf("/") !== -1 || firstTok.indexOf("~") === 0) {
            const parts = firstTok.split("/");
            const base = parts[parts.length - 1];
            taskObj.source_script = firstTok;
            taskObj.script_name = base;
            taskObj.root_path = base ? (root.rootDir + "/" + base) : "";
            let matched = null;
            for (let i = 0; i < root.localScripts.length; i++) {
                if (root.localScripts[i].name === base) {
                    matched = root.localScripts[i];
                    break;
                }
            }
            taskObj.root_exists = matched ? !!matched.root_exists : false;
            taskObj.can_register_root = /^[A-Za-z0-9._-]+$/.test(base);
        } else {
            taskObj.can_register_root = false;
        }
    }

    function stepHasRoot(step) {
        if (!step || !step.tasks)
            return false;
        for (let i = 0; i < step.tasks.length; i++) {
            if (step.tasks[i].run_as_root || step.tasks[i].root_exists)
                return true;
        }
        return false;
    }

    function stepNeedsUpdate(step) {
        if (!step || !step.tasks)
            return false;
        for (let i = 0; i < step.tasks.length; i++) {
            if (step.tasks[i].needs_update)
                return true;
        }
        return false;
    }

    Component.onCompleted: reloadState()

    Process {
        id: ctlProc
        property string mode: ""
        property string outBuf: ""
        property string errBuf: ""

        stdout: SplitParser {
            onRead: data => {
                ctlProc.outBuf += data + "\n";
            }
        }
        stderr: SplitParser {
            onRead: data => {
                ctlProc.errBuf += data + "\n";
            }
        }
        onExited: code => {
            root.busy = false;
            const raw = ctlProc.outBuf.trim();
            if (!raw) {
                root.bannerIsError = true;
                root.bannerText = ctlProc.errBuf.trim() || ("執行失敗 (code " + code + ")");
                return;
            }
            try {
                const parsed = JSON.parse(raw);
                root.applyBackendResponse(parsed, ctlProc.mode !== "state");
            } catch (e) {
                root.bannerIsError = true;
                root.bannerText = "解析輸出失敗：" + e;
            }
        }
    }

    Process {
        id: importProc
        property int targetTaskIndex: -1
        property string outBuf: ""
        property string errBuf: ""

        stdout: SplitParser {
            onRead: data => {
                importProc.outBuf += data + "\n";
            }
        }
        stderr: SplitParser {
            onRead: data => {
                importProc.errBuf += data + "\n";
            }
        }
        onExited: code => {
            root.busy = false;
            const raw = importProc.outBuf.trim();
            if (!raw) {
                root.bannerIsError = true;
                root.bannerText = importProc.errBuf.trim() || ("匯入失敗 (code " + code + ")");
                return;
            }
            try {
                const res = JSON.parse(raw);
                if (!res || !res.ok) {
                    root.bannerIsError = true;
                    root.bannerText = (res && res.error) ? res.error : "匯入腳本失敗";
                    return;
                }
                if (res.cancelled)
                    return;
                if (res.local_scripts)
                    root.localScripts = res.local_scripts;
                const imp = res.imported_script;
                if (imp) {
                    if (importProc.targetTaskIndex < 0) {
                        root.addTask(imp);
                    } else {
                        const step = root.currentStep();
                        if (step && step.tasks && importProc.targetTaskIndex < step.tasks.length) {
                            const taskObj = step.tasks[importProc.targetTaskIndex];
                            taskObj.command_text = imp.path;
                            taskObj.source_script = imp.path;
                            taskObj.script_name = imp.name;
                            taskObj.root_path = root.rootDir + "/" + imp.name;
                            taskObj.root_exists = !!imp.root_exists;
                            taskObj.local_exists = true;
                            taskObj.can_register_root = true;
                            if (!taskObj.name || taskObj.name.indexOf("task-") === 0)
                                taskObj.name = imp.name.replace(/\.(sh|py)$/i, "");
                            root.tasksRevision += 1;
                            root.dirty = true;
                        }
                    }
                }
                if (res.message) {
                    root.bannerIsError = false;
                    root.bannerText = res.message;
                }
            } catch (e) {
                root.bannerIsError = true;
                root.bannerText = "解析匯入結果失敗：" + e;
            }
        }
    }

    // M3 元件：膠囊按鈕
    component M3Button: Rectangle {
        id: btn
        property string text: ""
        property string variant: "tonal" // filled | tonal | outlined | danger
        property bool enabled: true
        signal clicked()

        implicitHeight: 38
        implicitWidth: btnLabel.implicitWidth + 28
        radius: height / 2
        opacity: enabled ? (btnMouse.pressed ? 0.85 : (btnMouse.containsMouse ? 0.94 : 1.0)) : 0.45

        color: {
            if (variant === "filled")
                return root.theme.primary;
            if (variant === "danger")
                return root.theme.error_container;
            if (variant === "outlined")
                return "transparent";
            return root.theme.secondary_container;
        }
        border.width: variant === "outlined" ? 1 : 0
        border.color: root.theme.outline

        Behavior on opacity { NumberAnimation { duration: 120 } }

        Text {
            id: btnLabel
            anchors.centerIn: parent
            text: btn.text
            font.pixelSize: 13
            font.weight: Font.Medium
            color: {
                if (variant === "filled")
                    return root.theme.on_primary;
                if (variant === "danger")
                    return root.theme.on_error_container;
                if (variant === "outlined")
                    return root.theme.primary;
                return root.theme.on_secondary_container;
            }
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.enabled
            cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    // M3 元件：文字輸入框
    component M3TextField: TextField {
        id: tf
        implicitHeight: 38
        font.pixelSize: 13
        color: root.theme.on_surface
        placeholderTextColor: root.theme.on_surface_variant
        leftPadding: 12
        rightPadding: 12
        background: Rectangle {
            radius: 10
            color: root.theme.surface_container_lowest
            border.width: tf.activeFocus ? 2 : 1
            border.color: tf.activeFocus ? root.theme.primary : root.theme.outline_variant
        }
    }

    // M3 元件：圓形圖示按鈕（使用 Material 3 State Layer 避免 transparent 漸變閃爍）
    component M3IconBtn: Item {
        id: iconBtn
        property string iconText: ""
        property bool enabled: true
        signal clicked()

        implicitWidth: 28
        implicitHeight: 28
        opacity: enabled ? 1.0 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.theme.on_surface
            opacity: !iconBtn.enabled ? 0.0 : (iconMouse.pressed ? 0.14 : (iconMouse.containsMouse ? 0.09 : 0.0))

            Behavior on opacity { NumberAnimation { duration: 100 } }
        }

        Text {
            anchors.centerIn: parent
            text: iconBtn.iconText
            font.pixelSize: 13
            color: root.theme.on_surface_variant
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: iconBtn.enabled
            preventStealing: true
            cursorShape: iconBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: iconBtn.clicked()
        }
    }

    // M3 元件：Material You 風格腳本下拉選單
    component M3ScriptMenu: Popup {
        id: m3Menu
        property int targetTaskIndex: -1
        signal scriptSelected(var scriptObj)

        padding: 6
        width: Math.max(260, menuCol.implicitWidth + 12)
        y: parent ? (parent.height + 6) : 0
        x: parent ? Math.min(0, parent.width - width) : 0
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 140; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 140; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 90 }
        }

        background: Rectangle {
            radius: 16
            color: root.theme.surface_container_high
            border.width: 1
            border.color: root.theme.outline_variant
        }

        contentItem: ColumnLayout {
            id: menuCol
            spacing: 4

            Repeater {
                model: root.localScripts
                delegate: Item {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 36
                    implicitWidth: itemRow.implicitWidth + 20

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: root.theme.secondary_container
                        opacity: itemMouse.containsMouse ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 90 } }
                    }

                    RowLayout {
                        id: itemRow
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            font.pixelSize: 13
                            color: itemMouse.containsMouse ? root.theme.on_secondary_container : root.theme.on_surface
                        }

                        Rectangle {
                            visible: !!modelData.root_exists
                            radius: 8
                            color: root.theme.primary_container
                            implicitWidth: menuRootLbl.implicitWidth + 12
                            implicitHeight: 20

                            Text {
                                id: menuRootLbl
                                anchors.centerIn: parent
                                text: "系統級"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: root.theme.on_primary_container
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            m3Menu.close();
                            m3Menu.scriptSelected(modelData);
                        }
                    }
                }
            }

            Rectangle {
                visible: root.localScripts.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.topMargin: 2
                Layout.bottomMargin: 2
                height: 1
                color: root.theme.outline_variant
                opacity: 0.55
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 38
                implicitWidth: browseRow.implicitWidth + 20

                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: root.theme.primary_container
                    opacity: browseMouse.containsMouse ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 90 } }
                }

                RowLayout {
                    id: browseRow
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: "瀏覽外部腳本並複製..."
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: browseMouse.containsMouse ? root.theme.on_primary_container : root.theme.primary
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "↗"
                        font.pixelSize: 12
                        color: browseMouse.containsMouse ? root.theme.on_primary_container : root.theme.primary
                    }
                }

                MouseArea {
                    id: browseMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        m3Menu.close();
                        root.browseAndImportScript(m3Menu.targetTaskIndex);
                    }
                }
            }
        }
    }

    // M3 元件：開關
    component M3Switch: Item {
        id: sw
        property bool checked: false
        property bool enabled: true
        signal toggled(bool value)

        implicitWidth: 48
        implicitHeight: 28
        opacity: enabled ? 1.0 : 0.45

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: sw.checked ? root.theme.primary : root.theme.surface_container_highest
            border.width: sw.checked ? 0 : 1.5
            border.color: root.theme.outline

            Behavior on color { ColorAnimation { duration: 150 } }

            Rectangle {
                width: sw.checked ? 20 : 16
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: sw.checked ? parent.width - width - 4 : 6
                color: sw.checked ? root.theme.on_primary : root.theme.outline

                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 150 } }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: sw.enabled
            cursorShape: sw.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                sw.checked = !sw.checked;
                sw.toggled(sw.checked);
            }
        }
    }

    FloatingWindow {
        id: configWindow
        title: "VelLoader 啟動設定"
        implicitWidth: 1060
        implicitHeight: 740
        minimumSize: Qt.size(840, 580)
        visible: true
        color: root.theme.background

        onVisibleChanged: {
            if (visible) {
                root.windowReady = true;
            } else if (root.windowReady) {
                root.closed();
                Qt.quit();
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            // 頂部標題列 (Material You Top App Bar)
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "VelLoader 啟動設定"
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        color: root.theme.on_surface
                    }
                    Text {
                        text: "~/.config/niri/configs/vel-loader-startup-list.json  ·  系統級腳本目錄：" + root.rootDir
                        font.pixelSize: 12
                        color: root.theme.on_surface_variant
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    visible: root.dirty
                    radius: 12
                    color: root.theme.tertiary_container
                    implicitWidth: dirtyLbl.implicitWidth + 18
                    implicitHeight: 26

                    Text {
                        id: dirtyLbl
                        anchors.centerIn: parent
                        text: "尚未儲存"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: root.theme.on_tertiary_container
                    }
                }

                M3Button {
                    text: "重新載入"
                    variant: "outlined"
                    enabled: !root.busy
                    onClicked: root.reloadState()
                }

                M3Button {
                    text: root.busy ? "處理中..." : "儲存並套用"
                    variant: "filled"
                    enabled: !root.busy
                    onClicked: root.saveAll()
                }
            }

            // 狀態提示橫幅
            Rectangle {
                visible: root.bannerText !== ""
                Layout.fillWidth: true
                implicitHeight: bannerRow.implicitHeight + 16
                radius: 14
                color: root.bannerIsError ? root.theme.error_container : root.theme.secondary_container

                RowLayout {
                    id: bannerRow
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: root.bannerText
                        wrapMode: Text.Wrap
                        font.pixelSize: 13
                        color: root.bannerIsError ? root.theme.on_error_container : root.theme.on_secondary_container
                    }

                    Text {
                        text: "✕"
                        font.pixelSize: 14
                        color: root.bannerIsError ? root.theme.on_error_container : root.theme.on_secondary_container
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.bannerText = ""
                        }
                    }
                }
            }

            // 主內容雙欄版面
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                // 左側欄：全局參數 + 步驟順序
                Rectangle {
                    Layout.preferredWidth: 320
                    Layout.fillHeight: true
                    radius: 20
                    color: root.theme.surface_container_low

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        // 全局參數卡
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: globalCol.implicitHeight + 24
                            radius: 16
                            color: root.theme.surface_container

                            ColumnLayout {
                                id: globalCol
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 10

                                Text {
                                    text: "全局設定"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: root.theme.on_surface
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: "預設超時 (ms)"
                                        font.pixelSize: 12
                                        color: root.theme.on_surface_variant
                                        Layout.fillWidth: true
                                    }

                                    M3TextField {
                                        Layout.preferredWidth: 110
                                        text: String(root.defaultTimeoutMs)
                                        validator: IntValidator { bottom: 1000; top: 600000 }
                                        onTextEdited: {
                                            const v = parseInt(text);
                                            if (!isNaN(v) && v >= 1000) {
                                                root.defaultTimeoutMs = v;
                                                root.dirty = true;
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: "關閉非預期視窗"
                                        font.pixelSize: 12
                                        color: root.theme.on_surface_variant
                                        Layout.fillWidth: true
                                    }

                                    M3Switch {
                                        checked: root.closeUnexpectedWindows
                                        onToggled: val => {
                                            root.closeUnexpectedWindows = val;
                                            root.dirty = true;
                                        }
                                    }
                                }
                            }
                        }

                        // 步驟序列標題
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "啟動步驟順序"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: root.theme.on_surface
                                Layout.fillWidth: true
                            }

                            M3Button {
                                text: "+ 新增步驟"
                                implicitHeight: 30
                                onClicked: root.addStep()
                            }
                        }

                        // 步驟清單
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            ColumnLayout {
                                width: parent.width
                                spacing: 8

                                Repeater {
                                    model: root.stepsRevision >= 0 ? root.stepsData.length : 0

                                    delegate: Rectangle {
                                        required property int index
                                        readonly property var stepObj: root.stepsData[index]
                                        readonly property bool selected: index === root.selectedStepIndex

                                        Layout.fillWidth: true
                                        implicitHeight: stepRow.implicitHeight + 18
                                        radius: 14
                                        color: selected ? root.theme.secondary_container : root.theme.surface_container
                                        border.width: selected ? 1.5 : 0
                                        border.color: root.theme.primary

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.selectedStepIndex = index;
                                                root.tasksRevision += 1;
                                            }
                                        }

                                        RowLayout {
                                            id: stepRow
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 8

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 3

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: (index + 1) + ". " + (stepObj ? stepObj.name : "")
                                                    font.pixelSize: 13
                                                    font.weight: selected ? Font.DemiBold : Font.Medium
                                                    color: selected ? root.theme.on_secondary_container : root.theme.on_surface
                                                    elide: Text.ElideRight
                                                    opacity: (stepObj && stepObj.enabled) ? 1.0 : 0.5
                                                }

                                                RowLayout {
                                                    spacing: 6

                                                    Text {
                                                        text: ((stepObj && stepObj.tasks) ? stepObj.tasks.length : 0) + " 個任務"
                                                        font.pixelSize: 11
                                                        color: selected ? root.theme.on_secondary_container : root.theme.on_surface_variant
                                                    }

                                                    Rectangle {
                                                        visible: root.stepHasRoot(stepObj)
                                                        radius: 6
                                                        color: root.theme.primary_container
                                                        implicitWidth: rBadge.implicitWidth + 8
                                                        implicitHeight: 16
                                                        Text {
                                                            id: rBadge
                                                            anchors.centerIn: parent
                                                            text: "root"
                                                            font.pixelSize: 10
                                                            font.weight: Font.Medium
                                                            color: root.theme.on_primary_container
                                                        }
                                                    }

                                                    Rectangle {
                                                        visible: root.stepNeedsUpdate(stepObj)
                                                        radius: 6
                                                        color: root.theme.error_container
                                                        implicitWidth: uBadge.implicitWidth + 8
                                                        implicitHeight: 16
                                                        Text {
                                                            id: uBadge
                                                            anchors.centerIn: parent
                                                            text: "待更新"
                                                            font.pixelSize: 10
                                                            font.weight: Font.Medium
                                                            color: root.theme.on_error_container
                                                        }
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                spacing: 2
                                                z: 2

                                                M3IconBtn {
                                                    iconText: "↑"
                                                    implicitWidth: 26
                                                    implicitHeight: 26
                                                    enabled: index > 0
                                                    onClicked: root.moveStep(index, -1)
                                                }
                                                M3IconBtn {
                                                    iconText: "↓"
                                                    implicitWidth: 26
                                                    implicitHeight: 26
                                                    enabled: index < root.stepsData.length - 1
                                                    onClicked: root.moveStep(index, 1)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 右側欄：當前步驟細節與任務卡片
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 20
                    color: root.theme.surface_container_low

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        // 步驟編輯頂欄
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            visible: root.stepsData.length > 0

                            M3TextField {
                                Layout.fillWidth: true
                                placeholderText: "步驟名稱"
                                text: {
                                    const s = root.stepsData[root.selectedStepIndex];
                                    return (root.stepsRevision >= 0 && s) ? s.name : "";
                                }
                                onTextEdited: {
                                    const s = root.stepsData[root.selectedStepIndex];
                                    if (s) {
                                        s.name = text;
                                        root.dirty = true;
                                    }
                                }
                            }

                            Text {
                                text: "啟用"
                                font.pixelSize: 12
                                color: root.theme.on_surface_variant
                            }

                            M3Switch {
                                checked: {
                                    const s = root.stepsData[root.selectedStepIndex];
                                    return (root.stepsRevision >= 0 && s) ? !!s.enabled : true;
                                }
                                onToggled: val => {
                                    const s = root.stepsData[root.selectedStepIndex];
                                    if (s) {
                                        s.enabled = val;
                                        root.stepsRevision += 1;
                                        root.dirty = true;
                                    }
                                }
                            }

                            M3Button {
                                text: "+ 空白任務"
                                implicitHeight: 34
                                onClicked: root.addTask(null)
                            }

                            M3Button {
                                text: "+ 加入腳本"
                                variant: "filled"
                                implicitHeight: 34
                                onClicked: scriptPickerMenu.open()

                                M3ScriptMenu {
                                    id: scriptPickerMenu
                                    targetTaskIndex: -1
                                    onScriptSelected: scriptObj => root.addTask(scriptObj)
                                }
                            }

                            M3Button {
                                text: "刪除步驟"
                                variant: "danger"
                                implicitHeight: 34
                                onClicked: root.deleteStep(root.selectedStepIndex)
                            }
                        }

                        // 任務卡片捲動區
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            ColumnLayout {
                                width: parent.width
                                spacing: 12

                                Repeater {
                                    model: {
                                        const s = root.stepsData[root.selectedStepIndex];
                                        return (root.tasksRevision >= 0 && s && s.tasks) ? s.tasks.length : 0;
                                    }

                                    delegate: Rectangle {
                                        id: taskCard
                                        required property int index
                                        readonly property var stepObj: root.stepsData[root.selectedStepIndex]
                                        readonly property var taskObj: (stepObj && stepObj.tasks) ? stepObj.tasks[index] : null

                                        // 局部響應狀態（不重建 Repeater 也能即時刷新元件顯隱）
                                        property string uiWait: taskObj ? taskObj.wait : "exit"
                                        property string uiKillMode: taskObj ? taskObj.kill_mode : "auto"
                                        property bool uiRunAsRoot: taskObj ? !!taskObj.run_as_root : false
                                        property bool uiCanRoot: taskObj ? !!taskObj.can_register_root : false
                                        property bool uiRootExists: taskObj ? !!taskObj.root_exists : false
                                        property bool uiNeedsUpdate: taskObj ? !!taskObj.needs_update : false
                                        property string uiSourceScript: taskObj ? (taskObj.source_script || "") : ""
                                        property string uiScriptName: taskObj ? (taskObj.script_name || "") : ""

                                        Layout.fillWidth: true
                                        implicitHeight: cardCol.implicitHeight + 28
                                        radius: 16
                                        color: root.theme.surface_container

                                        ColumnLayout {
                                            id: cardCol
                                            anchors.fill: parent
                                            anchors.margins: 14
                                            spacing: 10

                                            // 任務卡片標題列
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                M3TextField {
                                                    Layout.preferredWidth: 180
                                                    placeholderText: "任務名稱"
                                                    text: taskObj ? taskObj.name : ""
                                                    onTextEdited: {
                                                        if (taskObj) {
                                                            taskObj.name = text;
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                Text {
                                                    text: "啟用"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                }

                                                M3Switch {
                                                    checked: taskObj ? !!taskObj.enabled : true
                                                    onToggled: val => {
                                                        if (taskObj) {
                                                            taskObj.enabled = val;
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }

                                                M3IconBtn {
                                                    iconText: "↑"
                                                    enabled: index > 0
                                                    onClicked: root.moveTask(index, -1)
                                                }
                                                M3IconBtn {
                                                    iconText: "↓"
                                                    enabled: stepObj && index < stepObj.tasks.length - 1
                                                    onClicked: root.moveTask(index, 1)
                                                }
                                                M3IconBtn {
                                                    iconText: "✕"
                                                    onClicked: root.deleteTask(index)
                                                }
                                            }

                                            // 指令列
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                Text {
                                                    text: "指令"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                    Layout.preferredWidth: 42
                                                }

                                                M3TextField {
                                                    id: cmdField
                                                    Layout.fillWidth: true
                                                    placeholderText: "執行指令或腳本路徑（純等待 layer 可留空）"
                                                    text: taskObj ? taskObj.command_text : ""
                                                    onTextEdited: {
                                                        if (taskObj) {
                                                            taskObj.command_text = text;
                                                            root.inferScriptForCommand(taskObj, text);
                                                            taskCard.uiCanRoot = !!taskObj.can_register_root;
                                                            taskCard.uiRootExists = !!taskObj.root_exists;
                                                            taskCard.uiSourceScript = taskObj.source_script || "";
                                                            taskCard.uiScriptName = taskObj.script_name || "";
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }

                                                M3Button {
                                                    text: "腳本..."
                                                    implicitHeight: 36
                                                    onClicked: taskScriptMenu.open()

                                                    M3ScriptMenu {
                                                        id: taskScriptMenu
                                                        targetTaskIndex: index
                                                        onScriptSelected: scriptObj => {
                                                            if (taskObj) {
                                                                taskObj.command_text = scriptObj.path;
                                                                cmdField.text = scriptObj.path;
                                                                taskObj.source_script = scriptObj.path;
                                                                taskObj.script_name = scriptObj.name;
                                                                taskObj.root_path = root.rootDir + "/" + scriptObj.name;
                                                                taskObj.root_exists = !!scriptObj.root_exists;
                                                                taskObj.can_register_root = true;
                                                                taskCard.uiSourceScript = scriptObj.path;
                                                                taskCard.uiScriptName = scriptObj.name;
                                                                taskCard.uiRootExists = !!scriptObj.root_exists;
                                                                taskCard.uiCanRoot = true;
                                                                root.dirty = true;
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            // 等待模式 + 超時 + kill_existing
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                Text {
                                                    text: "等待"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                    Layout.preferredWidth: 42
                                                }

                                                Repeater {
                                                    model: ["exit", "none", "layer", "window"]
                                                    delegate: Rectangle {
                                                        required property string modelData
                                                        readonly property bool active: taskCard.uiWait === modelData
                                                        implicitHeight: 28
                                                        implicitWidth: wChipLbl.implicitWidth + 18
                                                        radius: 14
                                                        color: active ? root.theme.primary : root.theme.surface_container_high

                                                        Text {
                                                            id: wChipLbl
                                                            anchors.centerIn: parent
                                                            text: modelData
                                                            font.pixelSize: 12
                                                            font.weight: active ? Font.Medium : Font.Normal
                                                            color: active ? root.theme.on_primary : root.theme.on_surface_variant
                                                        }

                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                if (taskObj) {
                                                                    taskObj.wait = modelData;
                                                                    taskCard.uiWait = modelData;
                                                                    if (modelData === "window" && taskObj.silent === false)
                                                                        taskObj.silent = true;
                                                                    root.dirty = true;
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                Text {
                                                    text: "超時 (ms)"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                }

                                                M3TextField {
                                                    Layout.preferredWidth: 92
                                                    implicitHeight: 32
                                                    placeholderText: "預設"
                                                    text: taskObj ? taskObj.timeout_ms : ""
                                                    onTextEdited: {
                                                        if (taskObj) {
                                                            taskObj.timeout_ms = text.replace(/[^\d]/g, "");
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }
                                            }

                                            // Layer 模式參數
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8
                                                visible: taskCard.uiWait === "layer"

                                                Text {
                                                    text: "圖層"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                    Layout.preferredWidth: 42
                                                }

                                                M3TextField {
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    placeholderText: "Wayland Layer 名稱（多個以逗號分隔，例如 dms:blurwallpaper, dms:bar）"
                                                    text: taskObj ? taskObj.layers_text : ""
                                                    onTextEdited: {
                                                        if (taskObj) {
                                                            taskObj.layers_text = text;
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }
                                            }

                                            // Window 模式參數
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10
                                                visible: taskCard.uiWait === "window"

                                                Text {
                                                    text: "靜默"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                    Layout.preferredWidth: 42
                                                }

                                                M3Switch {
                                                    checked: taskObj ? !!taskObj.silent : true
                                                    onToggled: val => {
                                                        if (taskObj) {
                                                            taskObj.silent = val;
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }

                                                Text {
                                                    text: "備用比對"
                                                    font.pixelSize: 12
                                                    color: root.theme.on_surface_variant
                                                }

                                                M3TextField {
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    placeholderText: "選填（預設自動追蹤 PID 與環境標記）"
                                                    text: taskObj ? taskObj.match_text : ""
                                                    onTextEdited: {
                                                        if (taskObj) {
                                                            taskObj.match_text = text;
                                                            root.dirty = true;
                                                        }
                                                    }
                                                }
                                            }

                                            // 系統級 Root 腳本授權卡片
                                            Rectangle {
                                                visible: taskCard.uiCanRoot || taskCard.uiRunAsRoot || taskCard.uiRootExists
                                                Layout.fillWidth: true
                                                implicitHeight: rootBoxCol.implicitHeight + 20
                                                radius: 12
                                                color: taskCard.uiNeedsUpdate ? root.theme.error_container : root.theme.surface_container_high

                                                ColumnLayout {
                                                    id: rootBoxCol
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    spacing: 6

                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 10

                                                        M3Switch {
                                                            checked: taskCard.uiRunAsRoot
                                                            onToggled: val => {
                                                                if (taskObj) {
                                                                    taskObj.run_as_root = val;
                                                                    taskCard.uiRunAsRoot = val;
                                                                    root.dirty = true;
                                                                }
                                                            }
                                                        }

                                                        ColumnLayout {
                                                            Layout.fillWidth: true
                                                            spacing: 2

                                                            Text {
                                                                text: "註冊為系統級腳本（開機以 root 身分免密碼執行）"
                                                                font.pixelSize: 12
                                                                font.weight: Font.Medium
                                                                color: taskCard.uiNeedsUpdate ? root.theme.on_error_container : root.theme.on_surface
                                                            }

                                                            Text {
                                                                Layout.fillWidth: true
                                                                wrapMode: Text.Wrap
                                                                font.pixelSize: 11
                                                                color: taskCard.uiNeedsUpdate ? root.theme.on_error_container : root.theme.on_surface_variant
                                                                text: {
                                                                    if (taskCard.uiRootExists && taskCard.uiNeedsUpdate)
                                                                        return "⚠ 偵測到本地腳本與系統級副本 (" + root.rootDir + "/" + taskCard.uiScriptName + ") 不一致：本地修改不會生效，請點「更新腳本」重新授權同步。";
                                                                    if (taskCard.uiRootExists)
                                                                        return "✓ 已授權並同步至系統級目錄：" + root.rootDir + "/" + taskCard.uiScriptName + "（本地後續修改需再次授權更新才會生效）。";
                                                                    if (taskCard.uiRunAsRoot)
                                                                        return "尚未套用：點擊右上角「儲存並套用」時將彈出 pkexec 授權視窗並複製至系統級目錄。";
                                                                    return "勾選並套用後，將透過 pkexec 複製腳本到 root 專屬目錄，防止非授權竄改。";
                                                                }
                                                            }
                                                        }

                                                        M3Button {
                                                            visible: taskCard.uiRootExists && taskCard.uiSourceScript !== ""
                                                            text: taskCard.uiNeedsUpdate ? "更新腳本（需授權）" : "更新腳本"
                                                            variant: taskCard.uiNeedsUpdate ? "filled" : "outlined"
                                                            implicitHeight: 32
                                                            enabled: !root.busy
                                                            onClicked: root.updateRootScript(taskCard.uiSourceScript, taskCard.uiScriptName)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
