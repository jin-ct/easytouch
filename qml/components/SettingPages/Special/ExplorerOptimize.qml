import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FluentUI
import Functions 1.0
import "../../Control"

FluScrollablePage{
    id: root
    title: qsTr("资源管理器专项优化")

    SettingItem {
        title: "窗口焦点助手"
        iconSource: FluentIcons.Favicon
        description: "保障新窗口获取焦点 (该功能Bug较多，不建议使用该功能)"
        controlDelegate:
            FluToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                checked: Config.settings.data.WindowFocusHelper.Enable
                onCheckedChanged: {
                    if (checked !== Config.settings.data.WindowFocusHelper.Enable)
                        Config.settings.set("WindowFocusHelper.Enable", checked)
                }
                onClicked: {
                    console.log("SettingChanged: (WindowFocusHelper.Enable)checked=", checked)
                }
            }
    }
}