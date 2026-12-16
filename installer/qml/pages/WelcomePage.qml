import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    id: welcomePage

    property int greetIndex: 0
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

        // 網路狀態表面卡片
        Rectangle {
            Layout.fillWidth: true
            Layout.maximumWidth: 680
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 58
            radius: M3Theme.radiusLarge
            color: (backend ? backend.networkOk : false) ? M3Theme.successContainer : M3Theme.dangerContainer

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    width: 10; height: 10; radius: 5
                    color: (backend ? backend.networkOk : false) ? M3Theme.textOnSuccessContainer : M3Theme.textOnDangerContainer
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Text {
                        text: (backend ? backend.networkOk : false) ? I18n.tr(I18n.lang, "net_ok_title") : I18n.tr(I18n.lang, "net_err_title")
                        color: (backend ? backend.networkOk : false) ? M3Theme.textOnSuccessContainer : M3Theme.textOnDangerContainer
                        font.family: M3Theme.uiFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: (backend ? backend.networkOk : false) ? I18n.tr(I18n.lang, "net_ok_desc") : I18n.tr(I18n.lang, "net_err_desc")
                        color: (backend ? backend.networkOk : false) ? M3Theme.textOnSuccessContainer : M3Theme.textOnDangerContainer
                        opacity: 0.85
                        font.family: M3Theme.uiFont
                        font.pixelSize: 11
                    }
                }

                Item { Layout.fillWidth: true }

                M3Button {
                    text: I18n.tr(I18n.lang, "btn_recheck")
                    filled: false
                    tonal: true
                    enabled: true
                    implicitHeight: 34
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: backend.check_network()
                }
            }
        }

        // 置中「開始設定」主按鈕
        M3Button {
            text: I18n.tr(I18n.lang, "btn_start")
            filled: true
            enabled: (backend ? backend.networkOk : false)
            implicitWidth: 200
            implicitHeight: 44
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            onClicked: root.navigateTo("ModePage.qml")
        }

        Item { Layout.fillHeight: true }
    }
}
