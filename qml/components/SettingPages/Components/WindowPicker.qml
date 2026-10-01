import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FluentUI
import Functions 1.0
import "../../Control"

MDropDownButton {
    id: root
    property var windowInfo: ({title: "", exeName: "", exePath: "", size: Qt.rect(0,0,0,0), className: "", style: 0})
    signal windowPicked()
    text: qsTr("选择窗口")
    isShowDownIcon: false
    menu.leftPadding: 10
    menu.rightPadding: 10
    menu.topPadding: 10
    menu.bottomPadding: 10
    menu.x: -menu.width+root.width
    menuContentItem: Item {
        QtObject {
            id: settings
            property bool matchingExeName: true
            property bool matchingWindowTitle: true
            property bool matchingWindowClass: true
            property bool matchingWindowStyle: true
        }
        Connections {
            enabled: menu.visible
            target: Global.windowMonitor
            function onTopWindowChangedQml(window) {
                if (window.exeName === appExeName)
                    return
                windowInfo.exeName = settings.matchingExeName ? window.exeName : ""
                windowInfo.title = settings.matchingWindowTitle ? window.title : ""
                windowInfo.className = settings.matchingWindowClass ? window.className : ""
                windowInfo.style = settings.matchingWindowStyle ? window.style : 0
                windowInfo.exePath = window.exePath
                windowInfo.size = window.size
                root.windowPicked()
                console.log("Window picked")
                menu.close()
            }
        }
        ColumnLayout {
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            onImplicitHeightChanged: {
                menu.height = implicitHeight + 20
            }
            onImplicitWidthChanged: {
                menu.width = implicitWidth + 20
            }
            spacing: 8
            FluText {
                text: qsTr("请点击目标窗口以使其置于顶层")
                font.pixelSize: 14
            }
            RowLayout {
                spacing: 6
                FluButton {
                    text: qsTr("取消选择")
                    onClicked: menu.close()
                }
                FluTextButton {
                    text: qsTr("最小化本窗口")
                    font.pixelSize: 12
                    onClicked: Window.window.showMinimized()
                }
            }
            FluCheckBox {
                id: only_match_exeName
                text: qsTr("仅匹配进程名称")
                onClicked: {
                    settings.matchingExeName = true
                    settings.matchingWindowTitle = !checked
                    settings.matchingWindowClass = !checked
                    settings.matchingWindowStyle = !checked
                }
            }
            ShowMoreItem {
                contentItem: ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    FluCheckBox {
                        text: qsTr("匹配进程名称")
                        checked: settings.matchingExeName
                        onClicked: {
                            settings.matchingExeName = checked
                        }
                    }
                    FluCheckBox {
                        text: qsTr("匹配窗口标题")
                        checked: settings.matchingWindowTitle
                        onClicked: {
                            settings.matchingWindowTitle = checked
                            only_match_exeName.checked = false
                        }
                    }
                    FluCheckBox {
                        text: qsTr("匹配窗口类名")
                        checked: settings.matchingWindowClass
                        onClicked: {
                            settings.matchingWindowClass = checked
                            only_match_exeName.checked = false
                        }
                    }
                    FluCheckBox {
                        text: qsTr("匹配窗口Style")
                        checked: settings.matchingWindowStyle
                        onClicked: {
                            settings.matchingWindowStyle = checked
                            only_match_exeName.checked = false
                        }
                    }
                }
            }
        }
    }
}