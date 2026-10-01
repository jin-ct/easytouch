import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FluentUI
import Functions 1.0
import "../Control"
import "./Components"

MScrollablePage {
    id: root
    title: qsTr("触控优化")

    readonly property var dataDefaults: ({
        xyThreshold: 12,
    })

    property var data: []

    property int rulesTick: 0
    property bool scrollToBottomPending: false

    function bumpRulesTick() {
        rulesTick++
    }

    function cloneObject(obj) {
        return JSON.parse(JSON.stringify(obj))
    }

    function itemAt(index) {
        if (index < 0 || index >= root.data.length)
            return null
        return root.data[index]
    }

    function makeDefaultCustomArgs() {
        return {
            xyThreshold: root.dataDefaults.xyThreshold,
            topMargin: 0,
            leftMargin: 0,
            rightMargin: 0,
            bottomMargin: 0
        }
    }

    function createRule(name, windowInfo) {
        var info = windowInfo || {}
        return {
            name: name,
            enable: true,
            exeName: info.exeName || "",
            windowTitle: info.title || "",
            windowClass: info.className || "",
            windowStyle: info.style | 0,
            customArgs: makeDefaultCustomArgs(),
            rules: []
        }
    }

    function applyWindowInfoToRule(index, windowInfo) {
        var rule = itemAt(index)
        if (!rule || !windowInfo)
            return
        rule.exeName = windowInfo.exeName || ""
        rule.windowTitle = windowInfo.title || ""
        rule.windowClass = windowInfo.className || ""
        rule.windowStyle = windowInfo.style | 0
        console.log("TouchPromote: window picked for rule", index, rule.exeName, rule.windowTitle, rule.windowClass, rule.windowStyle)
        // 重建委托会销毁 WindowPicker 自身，延后到事件循环里执行
        Qt.callLater(function () {
            root.refreshItems()
        })
    }

    function copyItem(index) {
        var source = itemAt(index)
        if (!source)
            return
        root.data.push(cloneObject(source))
        // 重建委托会销毁复制按钮自身，延后到事件循环里执行
        Qt.callLater(function () {
            root.refreshItems()
            root.scrollToBottom()
        })
    }

    function scrollToBottom() {
        scrollToBottomPending = true
        applyScrollToBottom()
        scrollToBottomDebounce.restart()
    }

    function applyScrollToBottom() {
        flickable.contentY = Math.max(0, flickable.contentHeight - flickable.height)
    }

    // root.data 是普通数组，没有变更通知，统一通过重建委托刷新视图
    function refreshItems() {
        rules_repeater.model = null
        rules_repeater.model = root.data.length
        bumpRulesTick()
    }

    Timer {
        id: scrollToBottomDebounce
        interval: 120
        onTriggered: {
            if (scrollToBottomPending)
                applyScrollToBottom()
            scrollToBottomPending = false
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignTop
        Layout.margins: 8
        Layout.fillWidth: true

        RowLayout {
            spacing: 4
            FluText {
                text: qsTr("规则管理")
                font.pixelSize: 15
            }
            FluIconButton {
                iconSource: FluentIcons.Unknown
                iconSize: 13
                onClicked: {
                    toolTip_rule.visible = true
                }
                FluTooltip {
                    id: toolTip_rule
                    visible: parent.hovered
                    text: qsTr("触控优化规则允许针对窗口定制优化方案，如将触控手势转为键鼠操作")
                }
            }
        }
        Item {
            Layout.fillWidth: true
        }
        RowLayout {
            spacing: 6
            FluFilledButton {
                text: qsTr("新建规则")
                onClicked: {
                    newRuleDialog.reset()
                    newRuleDialog.open()
                }
            }
            FluButton {
                text: qsTr("导入规则")
            }
            Item {
                id: configFile_controls
                property bool isShow: false
                implicitHeight: configFile_controls_container.childrenRect.height
                implicitWidth: isShow ? configFile_controls_container.childrenRect.width : 0
                clip: true
                RowLayout {
                    id: configFile_controls_container
                    spacing: 6
                    FluComboBox {
                        implicitWidth: 70
                        textRole: "text"
                        valueRole: "value"
                        model: configFile_model
                        currentIndex: 0
                        onActivated: {
                        }
                        ListModel { id: configFile_model }
                    }
                    FluIconButton {
                        iconSource: FluentIcons.FileExplorer
                        iconSize: 15
                        FluTooltip {
                            visible: parent.hovered
                            text: qsTr("显示配置文件目录")
                            delay: 200
                        }
                        onClicked: {
                            Qt.openUrlExternally(appDir + "/config/rules")
                        }
                    }
                }
                Behavior on implicitWidth {
                    NumberAnimation { duration: 88 }
                }
            }
            FluIconButton {
                iconSource: configFile_controls.isShow ? FluentIcons.ChevronRight : FluentIcons.More
                iconSize: 15
                FluTooltip {
                    visible: parent.hovered
                    text: qsTr("配置文件选项")
                    delay: 200
                }
                onClicked: {
                    configFile_controls.isShow = !configFile_controls.isShow
                }
            }
        }
    }
    Component {
        id: itemComponent
        SettingItemExpander {
            id: rule
            required property int index
            property var mData: root.data[index]
            title: mData.name
            expand: false
            iconSource: FluentIcons.TiltDown
            controlDelegate:
                FluToggleSwitch {
                    Layout.alignment: Qt.AlignVCenter
                    checked: mData.enable
                    onCheckedChanged: {
                        if (checked !== Config.settings.data.ToolBar.Enable)
                            root.data[index].enable = checked
                    }
                    onClicked: {
                        console.log("TouchPromoteRuleSwitch: (", mData.name, ")", checked)
                    }
                }
            contentHeight: subItem.implicitHeight
            ColumnLayout {
                id: subItem
                width: parent.width
                spacing: -1
                clip: true
                RowLayout {
                    spacing: 20
                    Layout.leftMargin: 16
                    Layout.topMargin: 32
                    Layout.rightMargin: 16
                    FluTextBox {
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 4
                        Layout.preferredWidth: 150
                        text: mData.name
                        onTextEdited: root.data[index].name = text
                        activeFocusOnTab: true
                        onFocusChanged: {
                            if (text === "" && !focus) {
                                showWarning(qsTr("请输入规则名称"))
                                parent.forceActiveFocus()
                            } else {
                                root.data = root.data
                            }
                        }
                        onEditingFinished: {
                            if (text !== "") {
                                root.data = root.data
                            }
                        }
                        FluText {
                            text: qsTr("*规则名称")
                            anchors.bottom: parent.top
                            anchors.left: parent.left
                            anchors.bottomMargin: 2
                        }
                    }
                    FluTextBox {
                        id: textBox_exeName
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 4
                        Layout.preferredWidth: 150
                        placeholderText: qsTr("example.exe")
                        text: mData.exeName
                        onTextEdited: root.data[index].exeName = text
                        activeFocusOnTab: true
                        FluText {
                            text: qsTr("*进程名称")
                            anchors.bottom: parent.top
                            anchors.left: parent.left
                            anchors.bottomMargin: 2
                        }
                    }
                    FluTextBox {
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 4
                        Layout.preferredWidth: 150
                        placeholderText: qsTr("选填，留空则不匹配")
                        text: mData.windowClass
                        onTextEdited: root.data[index].windowClass = text
                        activeFocusOnTab: true
                        FluText {
                            text: qsTr("窗口类名")
                            anchors.bottom: parent.top
                            anchors.left: parent.left
                            anchors.bottomMargin: 2
                        }
                    }
                }
                RowLayout {
                    spacing: 20
                    Layout.leftMargin: 16
                    Layout.topMargin: 32
                    Layout.rightMargin: 16
                    FluTextBox {
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 5
                        Layout.preferredWidth: 210
                        Layout.minimumWidth: 120
                        placeholderText: qsTr("选填，留空则不匹配")
                        text: mData.windowTitle
                        onTextEdited: root.data[index].windowTitle = text
                        activeFocusOnTab: true
                        FluText {
                            text: qsTr("窗口标题")
                            anchors.bottom: parent.top
                            anchors.left: parent.left
                            anchors.bottomMargin: 2
                        }
                    }
                    Item {
                        implicitWidth: textBox_exeName.width
                        implicitHeight: textBox_exeName.height
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 2
                        Layout.preferredWidth: 150
                        Layout.minimumWidth: 95
                        FluText {
                            text: qsTr("窗口Style")
                            anchors.bottom: parent.top
                            anchors.left: parent.left
                            anchors.bottomMargin: 2
                        }
                        WindowStyleSelectItem {
                            id: input_windowStyle
                            windowStyle: mData.windowStyle | 0
                            onWindowStyleChanged: {
                                var item = root.itemAt(index)
                                if (!item || item.windowStyle === windowStyle)
                                    return
                                item.windowStyle = windowStyle
                            }
                        }
                    }
                    RowLayout {
                        spacing: 6
                        Layout.fillWidth: true
                        Layout.horizontalStretchFactor: 5
                        Layout.preferredWidth: 270
                        FluIconButton {
                            iconSource: FluentIcons.Settings
                            iconSize: 15
                            FluTooltip {
                                visible: parent.hovered
                                text: qsTr("高级设置")
                            }
                            onClicked: {
                                advancedSettingsDialog.show(index)
                            }
                        }
                        FluIconButton {
                            iconSource: FluentIcons.Delete
                            iconSize: 15
                            FluTooltip {
                                visible: parent.hovered
                                text: qsTr("删除")
                            }
                            onClicked: {
                                deleteDialog.show(index)
                            }
                        }
                        FluIconButton {
                            iconSource: FluentIcons.Copy
                            iconSize: 15
                            FluTooltip {
                                visible: parent.hovered
                                text: qsTr("复制")
                            }
                            onClicked: {
                                copyItem(index)
                            }
                        }
                        WindowPicker {
                            onWindowPicked: {
                                root.applyWindowInfoToRule(index, root.cloneObject(windowInfo))
                            }
                        }
                        FluFilledButton {
                            text: qsTr("编辑规则")
                            onClicked: {
                                ruleEditor.scrollToOperationID = 0
                                ruleEditor.show(index)
                            }
                        }
                    }
                }
                RowLayout {
                    spacing: 20
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 32
                    Layout.bottomMargin: 16

                    TouchPromoteRuleList {
                        id: list_touchEvent
                        title: qsTr("触摸事件")
                        model: {
                            var tick = root.rulesTick
                            return mData.rules || []
                        }
                        textRole: "operationText"
                        Layout.fillWidth: true
                        Layout.preferredWidth: 200
                        selected: 1
                        onItemDoubleClicked: function(id) {
                            ruleEditor.scrollToOperation(id)
                            ruleEditor.show(index)
                        }
                        onEditClicked: function(id) {
                            ruleEditor.scrollToOperation(id)
                            ruleEditor.show(index)
                        }
                    }
                    TouchPromoteRuleList {
                        id: list_touchAction
                        property int eventID: list_touchEvent.selected
                        title: eventID === 0 ? qsTr("执行动作") : qsTr("执行动作 (事件") + eventID + ")"
                        model: {
                            var tick = root.rulesTick
                            if (!mData.rules || !mData.rules[eventID - 1])
                                return []
                            return mData.rules[eventID - 1].actions
                        }
                        textRole: "actionText"
                        enableSelect: false
                        Layout.fillWidth: true
                        Layout.preferredWidth: 200
                        onItemDoubleClicked: function(id) {
                            ruleEditor.scrollToAction(list_touchEvent.selected, id)
                            ruleEditor.show(index)
                        }
                        onEditClicked: function(id) {
                            ruleEditor.scrollToAction(list_touchEvent.selected, id)
                            ruleEditor.show(index)
                        }
                    }
                }
            }
        }
    }
    Repeater {
        id: rules_repeater
        model: root.data.length
        delegate: itemComponent
    }
    FluContentDialog {
        id: deleteDialog
        title: qsTr("删除")
        property int itemIndex: -1
        function show(index) {
            itemIndex = index
            open()
        }
        contentDelegate: Component {
            FluText {
                text: qsTr("确定要删除该项吗？")
                topPadding: 4
                leftPadding: 20
                rightPadding: 20
                bottomPadding: 4
            }
        }
        onPositiveClicked: {
            if (itemIndex < 0 || itemIndex >= root.data.length)
                return
            root.data.splice(itemIndex, 1)
            refreshItems()
            console.log("TouchPromote: rule deleted", itemIndex)
        }
    }
    FluContentDialog {
        id: advancedSettingsDialog
        title: qsTr("高级设置")
        property int itemIndex: -1
        function show(index) {
            itemIndex = index
            open()
        }
        contentDelegate: Component {
            ColumnLayout {
                property int index: advancedSettingsDialog.itemIndex
                anchors.left: parent.left
                anchors.leftMargin: 20
                spacing: 6
                FluText {
                    text: "接管操作区域与目标窗口边距 (px)"
                }
                RowLayout {
                    spacing: 20
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    RowLayout {
                        spacing: 10
                        FluText { text: qsTr("上边距"); }
                        FluTextBox {
                            Layout.preferredWidth: 72
                            cleanEnabled: false
                            text: String(root.data[index].customArgs.topMargin)
                            validator: IntValidator { bottom: -999999; top: 999999 }
                            onTextEdited: root.data[index].customArgs.topMargin = text === "" ? 0 : Number(text)
                        }
                    }
                    RowLayout {
                        spacing: 10
                        FluText { text: qsTr("下边距"); }
                        FluTextBox {
                            Layout.preferredWidth: 72
                            cleanEnabled: false
                            text: String(root.data[index].customArgs.bottomMargin)
                            validator: IntValidator { bottom: -999999; top: 999999 }
                            onTextEdited: root.data[index].customArgs.bottomMargin = text === "" ? 0 : Number(text)
                        }
                    }
                }
                RowLayout {
                    spacing: 20
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    RowLayout {
                        spacing: 10
                        FluText { text: qsTr("左边距"); }
                        FluTextBox {
                            Layout.preferredWidth: 72
                            cleanEnabled: false
                            text: String(root.data[index].customArgs.leftMargin)
                            validator: IntValidator { bottom: -999999; top: 999999 }
                            onTextEdited: root.data[index].customArgs.leftMargin = text === "" ? 0 : Number(text)
                        }
                    }
                    RowLayout {
                        spacing: 10
                        FluText { text: qsTr("右边距"); }
                        FluTextBox {
                            Layout.preferredWidth: 72
                            cleanEnabled: false
                            text: String(root.data[index].customArgs.rightMargin)
                            validator: IntValidator { bottom: -999999; top: 999999 }
                            onTextEdited: root.data[index].customArgs.rightMargin = text === "" ? 0 : Number(text)
                        }
                    }
                }
                FluText {
                    Layout.topMargin: 6
                    text: "X/Y滑动方向区分"
                }
                RowLayout {
                    spacing: 10
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    FluText { text: qsTr("阈值 (px)"); }
                    FluTextBox {
                        Layout.preferredWidth: 72
                        cleanEnabled: false
                        text: root.data[index].customArgs.xyThreshold || root.dataDefaults.xyThreshold
                        validator: IntValidator { bottom: -999999; top: 999999 }
                        onTextEdited: {
                            root.data[index].customArgs.xyThreshold = text === "" ? root.dataDefaults.xyThreshold : Number(text)
                        }
                    }
                }
            }
        }
        onPositiveClicked: {
            if (itemIndex < 0 || itemIndex >= root.data.length)
                return
            console.log("TouchPromote: advanced settings updated", itemIndex)
        }
    }
    FluContentDialog {
        id: newRuleDialog
        title: qsTr("新建规则")
        property string ruleName: ""
        property var windowInfo: null
        readonly property bool hasWindowInfo: windowInfo !== null
        function reset() {
            ruleName = ""
            windowInfo = null
        }
        contentDelegate: Component {
            ColumnLayout {
                spacing: 12
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.right: parent.right
                anchors.rightMargin: 20

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true
                    FluText {
                        text: qsTr("*规则名称")
                    }
                    FluTextBox {
                        id: textBox_newRuleName
                        Layout.preferredWidth: 320
                        placeholderText: qsTr("请输入规则名称")
                        text: newRuleDialog.ruleName
                        activeFocusOnTab: true
                        onTextEdited: newRuleDialog.ruleName = text
                    }
                }

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true
                    FluText {
                        text: qsTr("目标窗口")
                    }
                    RowLayout {
                        spacing: 10
                        FluTextBox {
                            Layout.preferredWidth: 220
                            readOnly: true
                            placeholderText: qsTr("未选择窗口")
                            text: newRuleDialog.hasWindowInfo
                                  ? (newRuleDialog.windowInfo.title ||
                                     newRuleDialog.windowInfo.exeName ||
                                     newRuleDialog.windowInfo.className ||
                                     newRuleDialog.windowInfo.style || "")
                                  : ""
                        }
                        WindowPicker {
                            onWindowPicked: {
                                newRuleDialog.windowInfo = root.cloneObject(windowInfo)
                            }
                        }
                    }
                }
            }
        }
        onPositiveClicked: {
            var newName = newRuleDialog.ruleName.trim()
            if (newName === "") {
                showWarning(qsTr("请输入规则名称"))
                Qt.callLater(function () {
                    newRuleDialog.open()
                })
                return
            }
            root.data.push(root.createRule(newName, newRuleDialog.windowInfo))
            root.refreshItems()
            root.scrollToBottom()
            console.log("TouchPromote: Added a new rule", newName)
        }

    }
    TouchPromoteRuleEditor {
        id: ruleEditor
        scrollToOperationID: 0
        onSave: {
            if (_index !== -1) {
                root.data[_index].rules = model
                root.bumpRulesTick()
            }
        }
        function show(index) {
            _index = index
            model = root.data[index].rules
            open(FluSheetType.Right)
        }
    }
}
