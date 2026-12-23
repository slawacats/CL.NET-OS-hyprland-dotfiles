import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Плоская карточка в духе кнопок воркспейсов waybar
Rectangle {
    id: card
    required property var n
    readonly property bool critical: n.urgency === NotificationUrgency.Critical
    readonly property string pic: n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : "")
    implicitHeight: body.implicitHeight + 20
    radius: Theme.radius
    color: Theme.surface
    border.width: critical ? 2 : 0
    border.color: Theme.red

    Row {
        id: body
        x: 10; y: 10
        width: parent.width - 20
        spacing: 10
        IconImage { id: img; visible: card.pic !== ""; source: card.pic; implicitSize: 40 }
        Column {
            width: parent.width - (img.visible ? 50 : 0)
            spacing: 4
            Label { width: parent.width - 20; text: card.n.summary; elide: Text.ElideRight }
            Label {
                width: parent.width
                text: card.n.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                font.weight: Font.Normal
                visible: text !== ""
            }
            Flow {
                width: parent.width
                spacing: 4
                Repeater {
                    model: card.n.actions
                    Btn {
                        required property var modelData
                        text: modelData.text
                        base: Theme.bg
                        onClicked: modelData.invoke()
                    }
                }
            }
        }
    }
    Btn { text: "×"; anchors { top: parent.top; right: parent.right; margins: 4 }
        onClicked: card.n.dismiss() }
}
