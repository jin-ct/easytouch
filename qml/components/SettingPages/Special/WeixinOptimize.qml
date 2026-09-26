import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FluentUI
import Functions 1.0
import "../../Control"

FluScrollablePage{
    id: root
    title: qsTr("微信专项优化")

    SettingItem {
        title: "微信触控优化"
        iconSource: FluentIcons.TiltDown
        description: "最新版微信已适配触控，该功能失去作用 (已自动关闭该功能，若需要可手动打开)"
        controlDelegate:
            FluToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                checked: Config.settings.data.WeChatTouchHelper.Enable
                onCheckedChanged: {
                    if (checked !== Config.settings.data.WeChatTouchHelper.Enable)
                        Config.settings.set("WeChatTouchHelper.Enable", checked)
                }
                onClicked: {
                    console.log("SettingChanged: (WeChatTouchHelper.Enable)checked=", checked)
                }
            }
    }
}