import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    id: welcomePage

    property int greetIndex: 0
    property int netFailCount: 0
    property bool wifiAutoPrompted: false
    property string selectedWifiSsid: ""
    property string selectedWifiSecurity: ""
    property string wifiErrorText: ""
    property string pendingPowerAction: "" // "reboot" | "poweroff"
    readonly property var greetTitles: [
        "歡迎安裝 VelOS",
        "欢迎安装 VelOS",
        "Welcome to VelOS",
        "VelOS へようこそ",
        "VelOS 에 오신 것을 환영합니다",
        "Willkommen bei VelOS",
        "Bienvenue dans VelOS",
        "Bienvenido a VelOS",
        "Добро пожаловать в VelOS"
    ]

    Timer {
        interval: 2500
        running: !(backend ? backend.networkOk : false)
        repeat: true
        onTriggered: backend.check_network()
    }

    // 寬限期：避免剛進入安裝精靈時 DHCP/網卡尚未就緒導致誤報並立即彈出 Wi-Fi 視窗
    Timer {
        id: wifiGraceTimer
        interval: 8000
        running: true
        repeat: false
        onTriggered: welcomePage.maybePromptWifi()
    }

    function getFailedNetworkStageLabel() {
        if (!backend) return ""
        var list = []
        if (backend.networkState === "error") list.push(I18n.tr(I18n.lang, "net_err_title"))
        if (backend.archMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_arch"))
        if (backend.aurMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_aur"))
        if (backend.githubMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_gh"))
        return list.join(" / ")
    }

    function maybePromptWifi() {
        if (!backend) return
        var allOk = backend.networkOk
            && backend.archMirrorState === "ok"
            && backend.aurMirrorState === "ok"
            && backend.githubMirrorState === "ok"
        if (allOk) {
            netFailCount = 0
            wifiAutoPrompted = false
            wifiErrorText = ""
            if (wifiDialog.opened) wifiDialog.close()
            return
        }
        var anyTesting = backend.networkState === "testing"
            || backend.archMirrorState === "testing"
            || backend.aurMirrorState === "testing"
            || backend.githubMirrorState === "testing"
        if (anyTesting) return

        var failedLabel = getFailedNetworkStageLabel()
        if (failedLabel !== "") {
            netFailCount += 1
            if (!wifiAutoPrompted && !wifiGraceTimer.running && netFailCount >= 1 && backend.hasWifi) {
                wifiAutoPrompted = true
                wifiErrorText = I18n.tr(I18n.lang, "wifi_switch_hint").replace("%1", failedLabel)
                wifiDialog.open()
                backend.scan_wifi()
            }
        }
    }

    Connections {
        target: backend
        function onNetworkStatusChanged() {
            welcomePage.maybePromptWifi()
        }
        function onMirrorStatusChanged() {
            welcomePage.maybePromptWifi()
        }
        function onWifiConnectFinished(ok, msg) {
            if (ok) {
                // 連線成功後重啟完整網路與鏡像站測速，若任一環節失敗將重新彈窗提示更換網路
                welcomePage.wifiErrorText = ""
                welcomePage.wifiAutoPrompted = false
                welcomePage.netFailCount = 0
                wifiDialog.close()
            } else {
                welcomePage.wifiErrorText = I18n.tr(I18n.lang, "wifi_err").replace("%1", msg)
            }
        }
    }

    // 多語言歡迎標題平滑淡入淡出輪播
    Timer {
        interval: 2800
        running: true
        repeat: true
        onTriggered: greetFadeAnim.restart()
    }

    SequentialAnimation {
        id: greetFadeAnim
        NumberAnimation {
            target: greetTitleText
            property: "opacity"
            to: 0.0
            duration: 320
            easing.type: Easing.InOutQuad
        }
        ScriptAction {
            script: welcomePage.greetIndex = (welcomePage.greetIndex + 1) % welcomePage.greetTitles.length
        }
        NumberAnimation {
            target: greetTitleText
            property: "opacity"
            to: 1.0
            duration: 380
            easing.type: Easing.InOutQuad
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // 頂部醒目語言切換列（支援三語直選 + Others 折疊擴展選單）
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Item { Layout.fillWidth: true }

            Rectangle {
                id: langBar
                height: 44
                implicitWidth: langRow.implicitWidth + 16
                radius: 22
                color: M3Theme.surfaceContainerLow
                border.width: 1.5
                border.color: M3Theme.primary

                RowLayout {
                    id: langRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "Language:"
                        color: M3Theme.primary
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        font.bold: true
                        Layout.leftMargin: 6
                        Layout.rightMargin: 2
                    }

                    Repeater {
                        model: [
                            { uiLang: "zh_TW", code: "zh_TW.UTF-8", label: "繁體中文" },
                            { uiLang: "zh_CN", code: "zh_CN.UTF-8", label: "简体中文" },
                            { uiLang: "en_US", code: "en_US.UTF-8", label: "English" }
                        ]
                        AbstractButton {
                            id: langBtn
                            property bool active: I18n.lang === modelData.uiLang
                            implicitHeight: 32
                            implicitWidth: langLbl.implicitWidth + 24
                            onClicked: {
                                I18n.lang = modelData.uiLang
                                root.installConfig.locale = modelData.code
                            }

                            background: Rectangle {
                                radius: 16
                                color: active ? M3Theme.primary : (langBtn.hovered ? M3Theme.surfaceContainerHigh : "transparent")
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                            contentItem: Text {
                                id: langLbl
                                text: modelData.label
                                color: active ? M3Theme.textOnPrimary : M3Theme.textOnSurface
                                font.family: M3Theme.uiFont
                                font.pixelSize: 13
                                font.weight: active ? Font.Bold : Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    AbstractButton {
                        id: othersBtn
                        property bool isOtherActive: ["zh_TW", "zh_CN", "en_US"].indexOf(I18n.lang) === -1
                        implicitHeight: 32
                        implicitWidth: othersLbl.implicitWidth + 24
                        onClicked: othersPopup.opened ? othersPopup.close() : othersPopup.open()

                        background: Rectangle {
                            radius: 16
                            color: othersBtn.isOtherActive ? M3Theme.primary : (othersBtn.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainer)
                            border.width: 1
                            border.color: M3Theme.outlineVariant
                        }
                        contentItem: Text {
                            id: othersLbl
                            property var langNames: ({
                                "ja_JP": "日本語 ▾",
                                "ko_KR": "한국어 ▾",
                                "de_DE": "Deutsch ▾",
                                "fr_FR": "Français ▾",
                                "es_ES": "Español ▾",
                                "ru_RU": "Русский ▾"
                            })
                            text: othersBtn.isOtherActive ? (langNames[I18n.lang] || "More ▾") : "More ▾"
                            color: othersBtn.isOtherActive ? M3Theme.textOnPrimary : M3Theme.textOnSurface
                            font.family: M3Theme.uiFont
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        Popup {
                            id: othersPopup
                            x: parent.width - width
                            y: parent.height + 6
                            width: 220
                            padding: 8
                            modal: false
                            focus: true
                            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                            background: Rectangle {
                                radius: M3Theme.radiusLarge
                                color: M3Theme.surfaceContainer
                                border.width: 1
                                border.color: M3Theme.outlineVariant
                            }

                            contentItem: ColumnLayout {
                                spacing: 4
                                Repeater {
                                    model: [
                                        { uiLang: "ja_JP", code: "ja_JP.UTF-8", label: "日本語", available: true },
                                        { uiLang: "ko_KR", code: "ko_KR.UTF-8", label: "한국어", available: true },
                                        { uiLang: "de_DE", code: "de_DE.UTF-8", label: "Deutsch", available: true },
                                        { uiLang: "fr_FR", code: "fr_FR.UTF-8", label: "Français", available: true },
                                        { uiLang: "es_ES", code: "es_ES.UTF-8", label: "Español", available: true },
                                        { uiLang: "ru_RU", code: "ru_RU.UTF-8", label: "Русский", available: true }
                                    ]
                                    AbstractButton {
                                        id: extraLangBtn
                                        Layout.fillWidth: true
                                        implicitHeight: 34
                                        enabled: modelData.available
                                        opacity: modelData.available ? 1.0 : 0.6
                                        onClicked: {
                                            I18n.lang = modelData.uiLang
                                            root.installConfig.locale = modelData.code
                                            othersPopup.close()
                                        }

                                        background: Rectangle {
                                            radius: 10
                                            color: extraLangBtn.hovered && extraLangBtn.enabled ? M3Theme.primaryContainer : "transparent"
                                        }
                                        contentItem: RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            Text {
                                                text: modelData.label
                                                color: M3Theme.textOnSurface
                                                font.family: M3Theme.uiFont
                                                font.pixelSize: 13
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                visible: !modelData.available
                                                text: "Soon"
                                                color: M3Theme.textOnSurfaceVariant
                                                font.family: M3Theme.uiFont
                                                font.pixelSize: 11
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

        Item { Layout.fillHeight: true }

        // 置中主視覺：Logo + 徽章 + 多語言 Fade 輪播歡迎標題 + 簡介
        Image {
            Layout.preferredWidth: 210
            Layout.preferredHeight: 60
            Layout.alignment: Qt.AlignHCenter
            source: Qt.resolvedUrl(M3Theme.isDark ? "../assets/VelOS_Logo_Text_Dark.svg" : "../assets/VelOS_Logo_Text.svg")
            sourceSize: Qt.size(420, 120)
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        Text {
            text: I18n.tr(I18n.lang, "welcome_badge")
            color: M3Theme.primary
            font.family: M3Theme.uiFont
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 1.1
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            id: greetTitleText
            text: welcomePage.greetTitles[welcomePage.greetIndex]
            color: M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 30
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: true
            Layout.preferredHeight: 44
        }

        Text {
            text: I18n.tr(I18n.lang, "welcome_desc")
            color: M3Theme.textOnSurfaceVariant
            font.family: M3Theme.uiFont
            font.pixelSize: 13
            lineHeight: 1.45
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
            Layout.maximumWidth: 640
            Layout.alignment: Qt.AlignHCenter
        }

        // 適用人群與理念聲明卡片
        Rectangle {
            Layout.fillWidth: true
            Layout.maximumWidth: 680
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: noticeCol.implicitHeight + 22
            radius: M3Theme.radiusLarge
            color: M3Theme.surfaceContainerLow
            border.color: M3Theme.outlineVariant

            ColumnLayout {
                id: noticeCol
                anchors.fill: parent
                anchors.margins: 11
                spacing: 4

                Text {
                    text: I18n.tr(I18n.lang, "notice_title")
                    color: M3Theme.primary
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Text {
                    text: I18n.tr(I18n.lang, "notice_intro")
                    color: M3Theme.textOnSurfaceVariant
                    font.family: M3Theme.uiFont
                    font.pixelSize: 12
                    lineHeight: 1.35
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    text: I18n.tr(I18n.lang, "notice_item1")
                    color: M3Theme.textOnSurface
                    font.family: M3Theme.uiFont
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    text: I18n.tr(I18n.lang, "notice_item2")
                    color: M3Theme.textOnSurface
                    font.family: M3Theme.uiFont
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
                Text {
                    text: I18n.tr(I18n.lang, "notice_item3")
                    color: M3Theme.textOnSurface
                    font.family: M3Theme.uiFont
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // 網路與四段式線路優選卡片（單一膠囊進度條含四段光條；離線版保留檢測，斷網仍可繼續）
        Rectangle {
            id: netOptCard
            Layout.fillWidth: true
            Layout.maximumWidth: 680
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 74
            radius: M3Theme.radiusLarge

            property bool allReady: backend
                ? (backend.networkOk
                    && backend.archMirrorState === "ok"
                    && backend.aurMirrorState === "ok"
                    && backend.githubMirrorState === "ok")
                : false
            property bool netFailed: backend ? backend.networkState === "error" : false
            property string failedMirrorsText: {
                if (!backend) return ""
                var list = []
                if (backend.archMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_arch"))
                if (backend.aurMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_aur"))
                if (backend.githubMirrorState === "error") list.push(I18n.tr(I18n.lang, "mirror_name_gh"))
                return list.join(" / ")
            }
            property bool hasError: netFailed || failedMirrorsText !== ""

            color: allReady
                ? M3Theme.successContainer
                : (hasError ? M3Theme.dangerContainer : M3Theme.surfaceContainerHigh)

            property color fgColor: allReady
                ? M3Theme.textOnSuccessContainer
                : (hasError ? M3Theme.textOnDangerContainer : M3Theme.textOnSurface)

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        width: 10; height: 10; radius: 5
                        color: netOptCard.allReady
                            ? M3Theme.textOnSuccessContainer
                            : (netOptCard.hasError ? M3Theme.textOnDangerContainer : M3Theme.primary)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: netOptCard.allReady
                                ? I18n.tr(I18n.lang, "net_ready_title")
                                : (netOptCard.netFailed
                                    ? I18n.tr(I18n.lang, "net_err_title")
                                    : (netOptCard.failedMirrorsText !== ""
                                        ? I18n.tr(I18n.lang, "mirror_err_title").replace("%1", netOptCard.failedMirrorsText)
                                        : I18n.tr(I18n.lang, "net_optimizing_title")))
                            color: netOptCard.fgColor
                            font.family: M3Theme.uiFont
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: netOptCard.allReady && backend
                                ? (backend.archMirrorDesc + "  ·  " + backend.aurMirrorDesc + "  ·  " + backend.githubMirrorDesc)
                                : (netOptCard.netFailed
                                    ? I18n.tr(I18n.lang, "net_err_desc")
                                    : (netOptCard.failedMirrorsText !== ""
                                        ? I18n.tr(I18n.lang, "mirror_err_desc")
                                        : I18n.tr(I18n.lang, "net_optimizing_desc")))
                            color: netOptCard.fgColor
                            opacity: 0.85
                            font.family: M3Theme.uiFont
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    M3Button {
                        visible: netOptCard.hasError && backend && backend.hasWifi
                        text: I18n.tr(I18n.lang, "wifi_btn")
                        filled: true
                        implicitHeight: 32
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: {
                            var fl = welcomePage.getFailedNetworkStageLabel()
                            welcomePage.wifiErrorText = fl !== "" ? I18n.tr(I18n.lang, "wifi_switch_hint").replace("%1", fl) : ""
                            wifiDialog.open()
                            if (backend) backend.scan_wifi()
                        }
                    }

                    M3Button {
                        text: I18n.tr(I18n.lang, "btn_recheck")
                        filled: false
                        tonal: true
                        enabled: true
                        implicitHeight: 32
                        Layout.alignment: Qt.AlignVCenter
                        onClicked: backend.check_network()
                    }
                }

                // 細條膠囊進度條：內含四段光條（無步驟文字）
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6
                    radius: 3
                    color: M3Theme.isDark ? "#26ffffff" : "#1a000000"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 1
                        spacing: 4

                        Repeater {
                            model: [
                                backend ? backend.networkState : "idle",
                                backend ? backend.archMirrorState : "idle",
                                backend ? backend.aurMirrorState : "idle",
                                backend ? backend.githubMirrorState : "idle"
                            ]
                            delegate: Rectangle {
                                id: segBar
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 2
                                color: modelData === "ok"
                                    ? (M3Theme.isDark ? "#4ade80" : "#22c55e")
                                    : (modelData === "error"
                                        ? M3Theme.danger
                                        : (modelData === "testing"
                                            ? M3Theme.primary
                                            : "transparent"))
                                opacity: modelData === "testing" ? 1.0 : 1.0
                                Behavior on color { ColorAnimation { duration: 220 } }

                                SequentialAnimation on opacity {
                                    running: modelData === "testing"
                                    loops: Animation.Infinite
                                    onRunningChanged: if (!running) segBar.opacity = 1.0
                                    NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                }
            }
        }

        // 置中「開始設定」與同尺寸「取消安裝」（重新啟動）按鈕（僅限第一屏）
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            spacing: 14

            M3Button {
                text: I18n.tr(I18n.lang, "btn_start")
                filled: true
                enabled: backend
                    ? (backend.offlineMode || (backend.networkOk
                        && backend.archMirrorState === "ok"
                        && backend.aurMirrorState === "ok"
                        && backend.githubMirrorState === "ok"))
                    : false
                implicitWidth: 200
                implicitHeight: 44
                onClicked: root.navigateTo("ModePage.qml")
            }

            M3Button {
                text: I18n.tr(I18n.lang, "btn_cancel_install")
                filled: false
                tonal: true
                implicitWidth: 200
                implicitHeight: 44
                onClicked: {
                    welcomePage.pendingPowerAction = "reboot"
                    powerConfirmDialog.open()
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    // OOBE 式 Wi-Fi 連線彈窗（網路失敗且偵測到無線網卡時自動觸發）
    Popup {
        id: wifiDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(520, parent ? parent.width - 64 : 520)
        height: Math.min(520, parent ? parent.height - 64 : 520)
        padding: 0
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape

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

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: I18n.tr(I18n.lang, "wifi_title")
                        color: M3Theme.textOnSurface
                        font.family: M3Theme.uiFont
                        font.pixelSize: 20
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr(I18n.lang, "wifi_desc")
                        color: M3Theme.textOnSurfaceVariant
                        font.family: M3Theme.uiFont
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
                M3Button {
                    text: I18n.tr(I18n.lang, "wifi_rescan")
                    filled: false
                    tonal: true
                    enabled: backend ? (!backend.wifiScanning && !backend.wifiConnecting) : false
                    implicitHeight: 34
                    onClicked: if (backend) backend.scan_wifi()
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
                    id: wifiList
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6
                    model: backend ? backend.wifiNetworks : []
                    clip: true
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: AbstractButton {
                        id: ssidItem
                        width: wifiList.width - 6
                        implicitHeight: 48
                        property bool isSel: welcomePage.selectedWifiSsid === modelData.ssid
                        onClicked: {
                            welcomePage.selectedWifiSsid = modelData.ssid
                            welcomePage.selectedWifiSecurity = modelData.security || ""
                            welcomePage.wifiErrorText = ""
                            wifiPwField.text = ""
                            if ((modelData.security || "") !== "") {
                                wifiPwField.forceActiveFocus()
                            }
                        }
                        background: Rectangle {
                            radius: 12
                            color: ssidItem.isSel
                                ? M3Theme.primaryContainer
                                : (ssidItem.hovered ? M3Theme.surfaceContainerHigh : "transparent")
                            border.width: ssidItem.isSel ? 1.5 : 0
                            border.color: M3Theme.primary
                        }
                        contentItem: RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 10
                            Text {
                                text: modelData.security ? "🔒" : "📶"
                                font.pixelSize: 14
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.ssid
                                color: ssidItem.isSel ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurface
                                font.family: M3Theme.uiFont
                                font.pixelSize: 14
                                font.weight: modelData.active || ssidItem.isSel ? Font.Bold : Font.Normal
                                elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.active
                                    ? I18n.tr(I18n.lang, "wifi_connected").replace("%1", "").trim()
                                    : (modelData.signal + "%")
                                color: modelData.active ? M3Theme.primary : M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 12
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !backend || (backend.wifiNetworks.length === 0)
                    text: (backend && backend.wifiScanning)
                        ? I18n.tr(I18n.lang, "wifi_scanning")
                        : I18n.tr(I18n.lang, "wifi_empty")
                    color: M3Theme.textOnSurfaceVariant
                    font.family: M3Theme.uiFont
                    font.pixelSize: 13
                }
            }

            M3TextField {
                id: wifiPwField
                visible: welcomePage.selectedWifiSsid !== "" && welcomePage.selectedWifiSecurity !== ""
                Layout.fillWidth: true
                placeholderText: I18n.tr(I18n.lang, "wifi_pw_ph") + " (" + welcomePage.selectedWifiSsid + ")"
                echoMode: TextInput.Password
                onAccepted: {
                    if (backend && !backend.wifiConnecting && welcomePage.selectedWifiSsid !== "") {
                        welcomePage.wifiErrorText = ""
                        backend.connect_wifi(welcomePage.selectedWifiSsid, text)
                    }
                }
            }

            Text {
                visible: welcomePage.wifiErrorText !== ""
                Layout.fillWidth: true
                text: welcomePage.wifiErrorText
                color: M3Theme.danger
                font.family: M3Theme.uiFont
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                M3Button {
                    text: I18n.tr(I18n.lang, "wifi_skip")
                    filled: false
                    tonal: true
                    onClicked: wifiDialog.close()
                }
                Item { Layout.fillWidth: true }
                M3Button {
                    text: (backend && backend.wifiConnecting)
                        ? I18n.tr(I18n.lang, "wifi_connecting")
                        : I18n.tr(I18n.lang, "wifi_connect")
                    filled: true
                    enabled: welcomePage.selectedWifiSsid !== "" && !(backend && backend.wifiConnecting)
                    onClicked: {
                        if (backend) {
                            welcomePage.wifiErrorText = ""
                            backend.connect_wifi(welcomePage.selectedWifiSsid, wifiPwField.text)
                        }
                    }
                }
            }
        }
    }

    // 取消安裝（重啟／關機）確認彈窗
    Popup {
        id: powerConfirmDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 420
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
            spacing: 14

            Text {
                text: welcomePage.pendingPowerAction === "reboot"
                    ? I18n.tr(I18n.lang, "confirm_reboot_t")
                    : I18n.tr(I18n.lang, "confirm_poweroff_t")
                color: M3Theme.textOnSurface
                font.family: M3Theme.uiFont
                font.pixelSize: 18
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                text: welcomePage.pendingPowerAction === "reboot"
                    ? I18n.tr(I18n.lang, "confirm_reboot_d")
                    : I18n.tr(I18n.lang, "confirm_poweroff_d")
                color: M3Theme.textOnSurfaceVariant
                font.family: M3Theme.uiFont
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 10
                Item { Layout.fillWidth: true }
                M3Button {
                    text: I18n.tr(I18n.lang, "btn_cancel")
                    filled: false
                    tonal: true
                    onClicked: powerConfirmDialog.close()
                }
                M3Button {
                    text: I18n.tr(I18n.lang, "btn_confirm")
                    filled: true
                    onClicked: {
                        powerConfirmDialog.close()
                        if (!backend) return
                        if (welcomePage.pendingPowerAction === "reboot") {
                            backend.reboot_system()
                        } else {
                            backend.poweroff_system()
                        }
                    }
                }
            }
        }
    }
}
