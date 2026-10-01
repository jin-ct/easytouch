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
    SettingItem {
        title: "自动退出微信"
        iconSource: FluentIcons.ErrorBadge12
        description: "当微信客户端所有窗口关闭时自动结束微信进程（强制结束微信进程，可能会导致微信未完成清理工作）"
        controlDelegate:
            FluToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                checked: Config.settings.data.WeChatOptimize.AutoStopExe.Enable
                onCheckedChanged: {
                    if (checked !== Config.settings.data.WeChatOptimize.AutoStopExe.Enable)
                        Config.settings.set("WeChatOptimize.AutoStopExe.Enable", checked)
                }
                onClicked: {
                    console.log("SettingChanged: (WeChatOptimize.AutoStopExe.Enable)checked=", checked)
                }
            }
    }
    SettingItemExpander {
        title: "禁用图片查看器自动OCR"
        iconSource: FluentIcons.DuplexPortraitTwoSidedLongEdge
        description: "禁用图片查看器自动文字识别功能，防止拖拽图片时误触，请手动退出微信后再开启（微信更新后暂时失效，会通过任务计划程序在开机时自动修复，也可以先退出微信然后展开该项后点击“修复禁用”）"
        controlDelegate:
            FluToggleSwitch {
                Layout.alignment: Qt.AlignVCenter
                checked: Config.settings.data.WeChatOptimize.OcrDisableHelper.Enable
                onCheckedChanged: {
                    if (!checked) {
                        if (Global.weChatOcrOptimize){
                            Global.weChatOcrOptimize.removeEmptyOcrFolder()
                            Global.weChatOcrOptimize.removeLogonTask()
                        }
                    }
                    if (checked !== Config.settings.data.WeChatOptimize.OcrDisableHelper.Enable)
                        Config.settings.set("WeChatOptimize.OcrDisableHelper.Enable", checked)
                }
                onClicked: {
                    console.log("SettingChanged: (WeChatOptimize.OcrDisableHelper.Enable)checked=", checked)
                }
            }
        contentHeight: disableOcrSubItem.implicitHeight
        ColumnLayout {
            id: disableOcrSubItem
            width: parent.width
            spacing: -1
            clip: true

            ExpandedItem {
                title: "手动修复禁用"
                controlDelegate:
                    FluButton {
                        text: "修复禁用"
                        onClicked: {
                            if (Global.weChatOcrOptimize) Global.weChatOcrOptimize.runDisableScript()
                        }
                    }
            }
            ExpandedItem {
                title: "禁用脚本目录"
                controlDelegate:
                    FluTextButton {
                        text: "资源管理器中显示"
                        onClicked: {
                            Qt.openUrlExternally(appDir + "/assets/script")
                        }
                    }
            }
        }
    }
}