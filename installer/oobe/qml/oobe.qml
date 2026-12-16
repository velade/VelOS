import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "theme"
import "components"
import "i18n"

ApplicationWindow {
    id: oobeRoot
    visible: true
    visibility: Window.FullScreen
    width: 960
    height: 640
    title: "VelOS OOBE"
    color: M3Theme.bg
    onClosing: function(close) { close.accepted = false }

    property int step: 0
    property bool applying: false
    property string errorMsg: ""
    property var allTimezones: []
    property var allLocales: []

    property string cfgTimezone: "Asia/Taipei"
    property string cfgLocale: "zh_TW.UTF-8"
    property string cfgUsername: ""
    property string cfgHostname: "velos"
    property string cfgPassword: ""

    property int greetIndex: 0
    readonly property var greetTitles: [
        "歡迎使用 VelOS", "欢迎使用 VelOS", "Welcome to VelOS",
        "VelOS へようこそ", "VelOS 에 오신 것을 환영합니다", "Willkommen bei VelOS",
        "Bienvenue dans VelOS", "Bienvenido a VelOS", "Добро пожаловать в VelOS"
    ]

    Component.onCompleted: {
        allTimezones = oobeBackend.get_timezones()
        allLocales = oobeBackend.get_locales()
    }

    Timer {
        interval: 2800
        running: step === 0
        repeat: true
        onTriggered: greetFade.restart()
    }

    SequentialAnimation {
        id: greetFade
        NumberAnimation { target: greetTxt; property: "opacity"; to: 0.0; duration: 300 }
        ScriptAction { script: oobeRoot.greetIndex = (oobeRoot.greetIndex + 1) % oobeRoot.greetTitles.length }
        NumberAnimation { target: greetTxt; property: "opacity"; to: 1.0; duration: 350 }
    }

    Connections {
        target: oobeBackend
        function onApplyFinished(ok, err) {
            oobeRoot.applying = false
            if (ok) {
                oobeBackend.enter_system()
            } else {
                oobeRoot.errorMsg = err
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: M3Theme.bg

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 64, 860)
            height: Math.min(parent.height - 64, 580)
            radius: M3Theme.radiusExtraLarge
            color: M3Theme.surfaceContainer
            border.width: 1
            border.color: M3Theme.outlineVariant

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 32
                spacing: 16

                // 步驟 0：語言選擇與歡迎
                ColumnLayout {
                    visible: oobeRoot.step === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            height: 42
                            implicitWidth: langRow.implicitWidth + 16
                            radius: 21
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
                                }

                                Repeater {
                                    model: [
                                        { uiLang: "zh_TW", code: "zh_TW.UTF-8", label: "繁體中文" },
                                        { uiLang: "zh_CN", code: "zh_CN.UTF-8", label: "简体中文" },
                                        { uiLang: "en_US", code: "en_US.UTF-8", label: "English" }
                                    ]
                                    AbstractButton {
                                        property bool active: I18n.lang === modelData.uiLang
                                        implicitHeight: 30
                                        implicitWidth: lTxt.implicitWidth + 20
                                        onClicked: { I18n.lang = modelData.uiLang; oobeRoot.cfgLocale = modelData.code }
                                        background: Rectangle { radius: 15; color: active ? M3Theme.primary : "transparent" }
                                        contentItem: Text {
                                            id: lTxt; text: modelData.label
                                            color: active ? M3Theme.textOnPrimary : M3Theme.textOnSurface
                                            font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold
                                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                        }
                                    }
                                }

                                AbstractButton {
                                    id: moreBtn
                                    property bool isOther: ["zh_TW", "zh_CN", "en_US"].indexOf(I18n.lang) === -1
                                    implicitHeight: 30
                                    implicitWidth: mTxt.implicitWidth + 20
                                    onClicked: morePop.opened ? morePop.close() : morePop.open()
                                    background: Rectangle {
                                        radius: 15
                                        color: moreBtn.isOther ? M3Theme.primary : M3Theme.surfaceContainer
                                        border.width: 1; border.color: M3Theme.outlineVariant
                                    }
                                    contentItem: Text {
                                        id: mTxt
                                        text: moreBtn.isOther ? I18n.lang + " ▾" : "More ▾"
                                        color: moreBtn.isOther ? M3Theme.textOnPrimary : M3Theme.textOnSurface
                                        font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold
                                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                    }
                                    Popup {
                                        id: morePop
                                        x: parent.width - width; y: parent.height + 6; width: 200; padding: 8
                                        background: Rectangle { radius: M3Theme.radiusLarge; color: M3Theme.surfaceContainer; border.color: M3Theme.outlineVariant }
                                        contentItem: ColumnLayout {
                                            spacing: 4
                                            Repeater {
                                                model: [
                                                    { uiLang: "ja_JP", code: "ja_JP.UTF-8", label: "日本語" },
                                                    { uiLang: "ko_KR", code: "ko_KR.UTF-8", label: "한국어" },
                                                    { uiLang: "de_DE", code: "de_DE.UTF-8", label: "Deutsch" },
                                                    { uiLang: "fr_FR", code: "fr_FR.UTF-8", label: "Français" },
                                                    { uiLang: "es_ES", code: "es_ES.UTF-8", label: "Español" },
                                                    { uiLang: "ru_RU", code: "ru_RU.UTF-8", label: "Русский" }
                                                ]
                                                AbstractButton {
                                                    Layout.fillWidth: true; implicitHeight: 32
                                                    onClicked: { I18n.lang = modelData.uiLang; oobeRoot.cfgLocale = modelData.code; morePop.close() }
                                                    background: Rectangle { radius: 8; color: parent.hovered ? M3Theme.primaryContainer : "transparent" }
                                                    contentItem: Text {
                                                        text: modelData.label; color: M3Theme.textOnSurface
                                                        font.family: M3Theme.uiFont; font.pixelSize: 13
                                                        verticalAlignment: Text.AlignVCenter; leftPadding: 10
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

                    Rectangle {
                        width: 72; height: 72; radius: 22; color: "#ffffff"
                        border.color: M3Theme.outlineVariant
                        Layout.alignment: Qt.AlignHCenter
                        Image {
                            anchors.centerIn: parent; width: 46; height: 46
                            source: Qt.resolvedUrl("assets/logo.svg"); sourceSize: Qt.size(92, 92)
                            fillMode: Image.PreserveAspectFit; smooth: true
                        }
                    }

                    Text {
                        id: greetTxt
                        text: oobeRoot.greetTitles[oobeRoot.greetIndex]
                        color: M3Theme.textOnSurface
                        font.family: M3Theme.uiFont; font.pixelSize: 30; font.bold: true
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        Layout.fillWidth: true; Layout.preferredHeight: 44
                    }

                    Text {
                        text: I18n.tr(I18n.lang, "welcome_desc")
                        color: M3Theme.textOnSurfaceVariant
                        font.family: M3Theme.uiFont; font.pixelSize: 13; lineHeight: 1.45
                        wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                        Layout.fillWidth: true; Layout.maximumWidth: 580; Layout.alignment: Qt.AlignHCenter
                    }

                    Item { Layout.fillHeight: true }

                    M3Button {
                        text: I18n.tr(I18n.lang, "btn_start")
                        filled: true; implicitWidth: 200; implicitHeight: 44
                        Layout.alignment: Qt.AlignHCenter
                        onClicked: oobeRoot.step = 1
                    }
                }

                // 步驟 1：地區與時區
                ColumnLayout {
                    visible: oobeRoot.step === 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    Text { text: I18n.tr(I18n.lang, "locale_title"); color: M3Theme.textOnSurface; font.family: M3Theme.uiFont; font.pixelSize: 26; font.bold: true }
                    Text { text: I18n.tr(I18n.lang, "locale_desc"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 14 }

                    RowLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 18
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; spacing: 6
                            Text { text: I18n.tr(I18n.lang, "timezone_label") + " (" + oobeRoot.cfgTimezone + ")"; color: M3Theme.primary; font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold }
                            M3FilterSelect {
                                Layout.fillWidth: true; Layout.fillHeight: true
                                modelDataList: oobeRoot.allTimezones; selectedValue: oobeRoot.cfgTimezone; isObjectModel: false
                                searchPlaceholder: "Search timezone..."
                                onItemPicked: function(v) { oobeRoot.cfgTimezone = v }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; spacing: 6
                            Text { text: I18n.tr(I18n.lang, "locale_label") + " (" + oobeRoot.cfgLocale + ")"; color: M3Theme.primary; font.family: M3Theme.uiFont; font.pixelSize: 13; font.weight: Font.DemiBold }
                            M3FilterSelect {
                                Layout.fillWidth: true; Layout.fillHeight: true
                                modelDataList: oobeRoot.allLocales; selectedValue: oobeRoot.cfgLocale; isObjectModel: true
                                searchPlaceholder: "Search locale..."
                                onItemPicked: function(v) { oobeRoot.cfgLocale = v }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; onClicked: oobeRoot.step = 0 }
                        Item { Layout.fillWidth: true }
                        M3Button { text: I18n.tr(I18n.lang, "btn_next"); filled: true; onClicked: oobeRoot.step = 2 }
                    }
                }

                // 步驟 2：建立帳號並完成 OOBE
                ColumnLayout {
                    visible: oobeRoot.step === 2
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    Text { text: I18n.tr(I18n.lang, "user_title"); color: M3Theme.textOnSurface; font.family: M3Theme.uiFont; font.pixelSize: 26; font.bold: true }
                    Text { text: I18n.tr(I18n.lang, "user_desc"); color: M3Theme.textOnSurfaceVariant; font.family: M3Theme.uiFont; font.pixelSize: 14 }

                    M3TextField { id: uField; Layout.fillWidth: true; placeholderText: I18n.tr(I18n.lang, "user_ph"); onTextChanged: oobeRoot.cfgUsername = text.trim() }
                    M3TextField { id: hField; Layout.fillWidth: true; text: "velos"; placeholderText: I18n.tr(I18n.lang, "host_ph"); onTextChanged: oobeRoot.cfgHostname = text.trim() }
                    M3TextField { id: pField; Layout.fillWidth: true; echoMode: TextInput.Password; placeholderText: I18n.tr(I18n.lang, "pass_ph"); onTextChanged: oobeRoot.cfgPassword = text }
                    M3TextField { id: p2Field; Layout.fillWidth: true; echoMode: TextInput.Password; placeholderText: I18n.tr(I18n.lang, "pass2_ph") }

                    Text {
                        visible: pField.text !== p2Field.text && p2Field.text.length > 0
                        text: I18n.tr(I18n.lang, "pass_mismatch"); color: M3Theme.danger; font.family: M3Theme.uiFont; font.pixelSize: 13
                    }
                    Text {
                        visible: oobeRoot.errorMsg !== ""
                        text: oobeRoot.errorMsg; color: M3Theme.danger; font.family: M3Theme.uiFont; font.pixelSize: 12
                        wrapMode: Text.WordWrap; Layout.fillWidth: true
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; enabled: !oobeRoot.applying; onClicked: oobeRoot.step = 1 }
                        Item { Layout.fillWidth: true }
                        M3Button {
                            text: oobeRoot.applying ? "..." : I18n.tr(I18n.lang, "btn_next")
                            filled: true
                            enabled: !oobeRoot.applying && uField.text.length > 0 && hField.text.length > 0 && pField.text.length > 0 && pField.text === p2Field.text
                            onClicked: {
                                oobeRoot.applying = true
                                oobeRoot.errorMsg = ""
                                oobeBackend.apply_oobe(JSON.stringify({
                                    "timezone": oobeRoot.cfgTimezone,
                                    "locale": oobeRoot.cfgLocale,
                                    "username": oobeRoot.cfgUsername,
                                    "hostname": oobeRoot.cfgHostname,
                                    "password": oobeRoot.cfgPassword
                                }))
                            }
                        }
                    }
                }
            }
        }
    }
}
