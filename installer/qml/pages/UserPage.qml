import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    id: page
    property bool usernameManuallyEdited: false
    property bool _syncingUsername: false
    readonly property bool usernameValid: /^[a-z_][a-z0-9_-]{0,31}$/.test(userField.text.trim()) && userField.text.trim() !== "root"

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
            id: displayField
            Layout.fillWidth: true
            placeholderText: I18n.tr(I18n.lang, "display_name_ph")
            onTextChanged: {
                var raw = text.trim()
                root.installConfig.displayName = raw
                if (!page.usernameManuallyEdited) {
                    page._syncingUsername = true
                    userField.text = (raw.length > 0 && backend) ? backend.sanitize_username(raw) : ""
                    page._syncingUsername = false
                }
            }
        }

        M3TextField {
            id: userField
            Layout.fillWidth: true
            placeholderText: I18n.tr(I18n.lang, "user_ph")
            onTextChanged: {
                if (!page._syncingUsername) {
                    page.usernameManuallyEdited = true
                }
                root.installConfig.username = text.trim()
            }
        }

        Text {
            visible: userField.text.trim().length > 0 && !page.usernameValid
            text: I18n.tr(I18n.lang, "user_account_invalid")
            color: M3Theme.danger
            font.family: M3Theme.uiFont
            font.pixelSize: 12
            wrapMode: Text.WordWrap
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

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; onClicked: stackView.pop() }
            Item { Layout.fillWidth: true }
            M3Button {
                text: I18n.tr(I18n.lang, "btn_next")
                filled: true
                enabled: displayField.text.trim().length > 0 &&
                         page.usernameValid &&
                         hostField.text.trim().length > 0 &&
                         passField.text.length > 0 &&
                         passField.text === passConfirmField.text
                onClicked: root.navigateTo("OptionalPage.qml")
            }
        }
    }
}
