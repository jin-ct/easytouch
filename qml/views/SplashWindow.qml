import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Functions 1.0
import FluentUI
import "../components/Control"

Window {
    id: win
    visible: true
    height: Screen.height
    width: Screen.width
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput

    property string exeName: ""
    property string exeIconId: ""
    property int duration: 0
    property int manualDuration: 0
    property point cursorPos: Qt.point(0, 0)
    property point cursorPosDefault: Qt.point(Screen.width/2, Screen.height*3/4)
    property bool multipleStart: false

    signal aboutDestroyed()

    Connections {
        enabled: Global.launchingHelper
        target: Global.launchingHelper

        function onWindowShownWithInfo(windowTile, exeName, exeIcon, cursorPos) {
            if (exeName === win.exeName) {
                aboutDestroyed()
                floatingTips.opacity = 0;
                main.opacity = 0;
            }
        }
    }

    Component.onCompleted: {
        // 若未检测到鼠标事件则将弹出点调至默认点
        if (!Global.mouseHook.getHasMouseEvent()) {
            main.x = (cursorPosDefault.x - main.width/2)
            main.y = (cursorPosDefault.x - main.width/2)
        }
        mainAnimationScale.start()
        mainAnimationX.start()
        mainAnimationY.start()
        win.flags = win.flags | Qt.WindowStaysOnTopHint
        win.flags = win.flags & ~Qt.WindowStaysOnTopHint
    }

    Rectangle {
        id: main
        width: 480
        height: 320
        radius: 10
        opacity: 0.96
        scale: 0.0
        x: (cursorPos.x - main.width/2)
        y: (cursorPos.y - main.height/2)

        Window {
            id: floatingTips
            visible: false
            height: floatingTipsRow.height
            width: floatingTipsRow.width
            color: "transparent"
            flags: Qt.Window | Qt.WindowDoesNotAcceptFocus | Qt.FramelessWindowHint | Qt.Tool
            x: win.width / 2 - floatingTips.width / 2
            y: main.y + main.height - (floatingTips.height + 12)

            Row {
                id: floatingTipsRow
                anchors.centerIn: parent
                spacing: 10
                opacity: floatingTips.opacity

                Text {
                    id: tipText
                    text: "易触控检测到 " + exeName + " 正在启动"
                    font.pixelSize: 11
                    color: "#6E6E6E"
                }

                Text {
                    text: "忽略此进程"
                    color: disableBtn.pressed ? "#337ecc" : "#409EFF"
                    font.pixelSize: 11
                    MouseArea {
                        id: disableBtn
                        anchors.fill: parent
                        onClicked: {
                            Global.launchingHelper.disableHelperForItem(win.exeName)
                            aboutDestroyed()
                            floatingTips.opacity = 0;
                            main.opacity = 0;
                        }
                    }
                }

                Text {
                    text: "关闭"
                    color: closeBtn.pressed ? "#337ecc" : "#409EFF"
                    font.pixelSize: 11
                    MouseArea {
                        id: closeBtn
                        anchors.fill: parent
                        onClicked: {
                            aboutDestroyed()
                            floatingTips.opacity = 0;
                            main.opacity = 0;
                        }
                    }
                }

                Behavior on opacity {
                    OpacityAnimator {
                        duration: 160
                    }
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12

            Image {
                cache: false
                source: "image://MImage/" + exeIconId
                anchors.horizontalCenter: parent.horizontalCenter
                mipmap:true
                width: 60
                height: 60
            }

            Rectangle {   // 空白占位
                height: 1
                width: 1
            }

            Text {
                text: "正在启动"
                font.pixelSize: 14
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#363636"
            }

            MProgressBar {
                width: 320
                duration: 880
                indeterminate: true
            }

            Text {
                text: qsTr("该软件启动较慢，请耐心等待")
                // 大于 6s 认为启动较慢 (若未记录启动时间则 duration <= 0, 不影响判断)
                visible:  win.manualDuration === 0 ? win.duration > 6000 : win.manualDuration > 6000
                font.pixelSize: 13
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#FF7F27"
            }
            Text {
                text: qsTr("请勿重复启动")
                visible: multipleStart
                font.pixelSize: 13
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#FF7F27"
            }
        }

        Timer {
            id: autoDestroyedTimer
            interval: win.manualDuration === 0 ? Config.launchingHelperCfg.get("AutoCloseDelayMs") : win.manualDuration
            onTriggered: {
                aboutDestroyed()
                floatingTips.opacity = 0;
                main.opacity = 0;
            }
            Component.onCompleted: {
                autoDestroyedTimer.start()
            }
        }

        Behavior on opacity {
            OpacityAnimator {
                duration: 160
                onRunningChanged: {
                    if (!running && main.opacity === 0) {
                        win.destroy()
                    }
                }
            }
        }

        ScaleAnimator {
            id: mainAnimationScale
            target: main
            from: 0.0
            to: 1.0
            duration: 260
            easing.type: Easing.InOutQuad
            onFinished: {
                floatingTips.visible = true
            }
        }
        XAnimator {
            id: mainAnimationX
            target: main
            to: (Screen.width - main.width)/2
            duration: 260
            easing.type: Easing.InOutQuad
        }
        YAnimator {
            id: mainAnimationY
            target: main
            to: (Screen.height - main.height)/2
            duration: 260
            easing.type: Easing.InOutQuad
        }
    }
}
