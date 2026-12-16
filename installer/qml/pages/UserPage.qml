import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        Text {
            text: I18n.tr(I18n.lang, "user_title")
            color: M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 28
            font.bold: true
        }

        Text {
            text: I18n.tr(I18n.lang, "user_desc")
            color: M3Theme.textOnSurfaceVariant
            font.family: M3Theme.uiFont
            font.pixelSize: 14
        }

        M3TextField {
            id: userField
            Layout.fillWidth: true
            placeholderText: I18n.tr(I18n.lang, "user_ph")
            onTextChanged: root.installConfig.username = text.trim()
        }

        M3TextField {
            id: hostField
            Layout.fillWidth: true
            text: "velos"
            placeholderText: I18n.tr(I18n.lang, "host_ph")
            onTextChanged: root.installConfig.hostname = text.trim()
        }

        M3TextField {
            id: passField
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: I18n.tr(I18n.lang, "pass_ph")
            onTextChanged: root.installConfig.password = text
        }

        M3TextField {
            id: passConfirmField
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: I18n.tr(I18n.lang, "pass2_ph")
        }

        Text {
            visible: passField.text !== passConfirmField.text && passConfirmField.text.length > 0
            text: I18n.tr(I18n.lang, "pass_mismatch")
            color: M3Theme.danger
            font.family: M3Theme.uiFont
            font.pixelSize: 13
        }

        // 可選預裝桌布包切換卡片
        M3OptionCard {
            title: I18n.tr(I18n.lang, "wall_title")
            subtitle: I18n.tr(I18n.lang, "wall_desc")
            selected: root.installConfig.installWallpapers
            onClicked: root.installConfig.installWallpapers = !root.installConfig.installWallpapers
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; onClicked: stackView.pop() }
            Item { Layout.fillWidth: true }
            M3Button {
                text: I18n.tr(I18n.lang, "btn_deploy")
                filled: true
                enabled: userField.text.length > 0 &&
                         hostField.text.length > 0 &&
                         passField.text.length > 0 &&
                         passField.text === passConfirmField.text
                onClicked: root.navigateTo("InstallPage.qml")
            }
        }
    }
}
