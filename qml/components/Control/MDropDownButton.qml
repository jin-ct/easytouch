import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic
import QtQuick.Window
import FluentUI

FluButton {
    id: control
    property bool isShowDownIcon: true
    property alias menuModal: menu.modal
    property alias menu: menu
    default property alias menuContentItem: menu.contentItem
    rightPadding: isShowDownIcon ? 35 : horizontalPadding
    FluIcon{
        visible: isShowDownIcon
        iconSource:FluentIcons.ChevronDown
        iconSize: 15
        anchors{
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        iconColor:control.textColor
    }
    Item{
        id: d
        property var window: Window.window
    }
    onClicked: {
        menu.y = control.height
        menu.open()
    }
    FluMenu{
        id:menu
        modal:true
        width: control.width
    }
}
