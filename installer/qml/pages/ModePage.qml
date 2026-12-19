import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"
import "../components"
import "../i18n"

Item {
    function makeSvgUri(innerPath, colorHex) {
        var svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="' + colorHex + '">' + innerPath + '</svg>'
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg)
    }

    // Material 風格簡潔線性/圓角圖示（不含三叉戟 USB 圖標）
    readonly property string iconDrivePath: '<path d="M4 5c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V7c0-1.1-.9-2-2-2H4zm0 2h16v6H4V7zm0 8h16v2H4v-2zm2-4h6v-1.5H6V11zm10.5 5.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5z"/>'
    readonly property string iconOemPath: '<path d="M12 2L3 7v10l9 5 9-5V7l-9-5zm0 2.3L18.6 8 12 11.7 5.4 8 12 4.3zM5 9.8l6 3.3v6.6l-6-3.3V9.8zm8 9.9v-6.6l6-3.3v6.6l-6 3.3z"/>'
    readonly property string iconFlashDrivePath: '<path d="M8 2.5A1.5 1.5 0 0 1 9.5 1h5A1.5 1.5 0 0 1 16 2.5V6h1a2 2 0 0 1 2 2v11a4 4 0 0 1-4 4H9a4 4 0 0 1-4-4V8a2 2 0 0 1 2-2h1V2.5zM10 3v3h4V3h-4zm-3 5v11a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2V8H7zm3.5 3.5a1 1 0 1 1 0 2 1 1 0 0 1 0-2zm3 0a1 1 0 1 1 0 2 1 1 0 0 1 0-2z"/>'
    readonly property string iconImageFilePath: '<path d="M6 2a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8l-6-6H6zm7 1.5L18.5 9H14a1 1 0 0 1-1-1V3.5zM12 11a4.5 4.5 0 1 1 0 9 4.5 4.5 0 0 1 0-9zm0 2a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5zm0 1.5a1 1 0 1 1 0 2 1 1 0 0 1 0-2z"/>'

    ColumnLayout {
        id: pageCol
        anchors.fill: parent
        spacing: 14

        Text {
            text: I18n.tr(I18n.lang, "mode_title")
            color: M3Theme.textOnSurface
            font.family: M3Theme.uiFont
            font.pixelSize: 28
            font.bold: true
        }

        Text {
            text: I18n.tr(I18n.lang, "mode_desc")
            color: M3Theme.textOnSurfaceVariant
            font.family: M3Theme.uiFont
            font.pixelSize: 14
        }

        Item { Layout.fillHeight: true }

        GridLayout {
            id: cardsGrid
            readonly property bool isWide: pageCol.width >= 720
            Layout.fillWidth: true
            Layout.maximumWidth: isWide ? 946 : pageCol.width
            Layout.alignment: Qt.AlignHCenter
            columns: isWide ? 4 : 2
            columnSpacing: isWide ? Math.max(10, Math.min(22, (pageCol.width - 700) * 0.12)) : 12
            rowSpacing: 12

            Repeater {
                property bool isDesktopTool: backend && backend.desktopLauncherMode !== ""
                model: [
                    {
                        mode: "local",
                        titleKey: "mode_local_title",
                        descKey: "mode_local_desc",
                        iconPath: iconDrivePath,
                        available: !isDesktopTool,
                        badgeKey: isDesktopTool ? "mode_boot_only" : "mode_go"
                    },
                    {
                        mode: "oem",
                        titleKey: "mode_oem_title",
                        descKey: "mode_oem_desc",
                        iconPath: iconOemPath,
                        available: !isDesktopTool,
                        badgeKey: isDesktopTool ? "mode_boot_only" : "mode_go"
                    },
                    {
                        mode: "usb_ventoy",
                        titleKey: "mode_usb_title",
                        descKey: "mode_usb_desc",
                        iconPath: iconFlashDrivePath,
                        available: !isDesktopTool || backend.desktopLauncherMode === "usb",
                        badgeKey: (!isDesktopTool || backend.desktopLauncherMode === "usb") ? "mode_go" : "mode_boot_only"
                    },
                    {
                        mode: "vtoy_image",
                        titleKey: (isDesktopTool && backend.desktopLauncherMode === "vhd") ? "mode_vtoy_desktop_title" : "mode_vtoy_title",
                        descKey: (isDesktopTool && backend.desktopLauncherMode === "vhd") ? "mode_vtoy_desktop_desc" : "mode_vtoy_desc",
                        iconPath: iconImageFilePath,
                        available: !isDesktopTool || backend.desktopLauncherMode === "vhd",
                        badgeKey: (!isDesktopTool || backend.desktopLauncherMode === "vhd") ? "mode_go" : "mode_boot_only"
                    }
                ]

                AbstractButton {
                    id: modeCard
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: cardsGrid.isWide
                        ? Math.min(390, Math.max(290, pageCol.height - 145))
                        : Math.min(250, Math.max(180, (pageCol.height - 165) / 2))
                    enabled: modelData.available
                    opacity: modelData.available ? 1.0 : 0.6

                    onClicked: {
                        root.installConfig.installMode = modelData.mode
                        if (modelData.mode === "usb_ventoy" || modelData.mode === "vtoy_image") {
                            root.installConfig.bootloader = "systemd-boot"
                        }
                        root.navigateTo("PartitionPage.qml")
                    }

                    background: Rectangle {
                        radius: M3Theme.radiusExtraLarge
                        color: !modeCard.enabled
                            ? M3Theme.surfaceContainerLow
                            : (modeCard.down ? M3Theme.primaryContainer : (modeCard.hovered ? M3Theme.surfaceContainerHigh : M3Theme.surfaceContainerLow))
                        border.width: modeCard.enabled ? 2 : 1
                        border.color: modeCard.enabled ? M3Theme.primary : M3Theme.outlineVariant
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    contentItem: ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: cardsGrid.isWide ? 16 : 12
                        spacing: cardsGrid.isWide ? 10 : 8

                        // 頂部 Material 風格圓角圖示容器
                        Rectangle {
                            width: cardsGrid.isWide ? 52 : 42
                            height: cardsGrid.isWide ? 52 : 42
                            radius: cardsGrid.isWide ? 16 : 12
                            color: modeCard.enabled ? M3Theme.primaryContainer : M3Theme.surfaceContainerHighest

                            Image {
                                anchors.centerIn: parent
                                width: cardsGrid.isWide ? 28 : 22
                                height: cardsGrid.isWide ? 28 : 22
                                sourceSize: Qt.size(56, 56)
                                source: makeSvgUri(
                                    modelData.iconPath,
                                    modeCard.enabled ? M3Theme.textOnPrimaryContainer : M3Theme.textOnSurfaceVariant
                                )
                                smooth: true
                            }
                        }

                        Text {
                            text: I18n.tr(I18n.lang, modelData.titleKey)
                            color: modeCard.enabled ? M3Theme.textOnSurface : M3Theme.textOnSurfaceVariant
                            font.family: M3Theme.uiFont
                            font.pixelSize: cardsGrid.isWide ? 17 : 15
                            font.bold: true
                            lineHeight: 1.2
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentWidth: width
                            contentHeight: descText.implicitHeight
                            clip: true
                            flickableDirection: Flickable.VerticalFlick
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            Text {
                                id: descText
                                width: parent.width - 4
                                text: I18n.tr(I18n.lang, modelData.descKey)
                                color: M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: cardsGrid.isWide ? 13 : 12
                                lineHeight: 1.3
                                wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: cardsGrid.isWide ? 38 : 34
                            radius: cardsGrid.isWide ? 19 : 17
                            color: modeCard.enabled ? M3Theme.primary : M3Theme.surfaceContainerHighest

                            Text {
                                anchors.centerIn: parent
                                text: I18n.tr(I18n.lang, modelData.badgeKey)
                                color: modeCard.enabled ? M3Theme.textOnPrimary : M3Theme.textOnSurfaceVariant
                                font.family: M3Theme.uiFont
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            M3Button { text: I18n.tr(I18n.lang, "btn_prev"); filled: false; onClicked: stackView.pop() }
            Item { Layout.fillWidth: true }
        }
    }
}
