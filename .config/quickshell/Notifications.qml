import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Mpris

Scope {
    id: root
    property bool dnd: false
    property bool open: false
    property int popups: 0
    readonly property int count: server.trackedNotifications.values.length
    function toggle() { open = !open }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        onNotification: n => n.tracked = true
    }
    IpcHandler {
        target: "notifs"
        function toggle(): void { root.toggle() }
        function dnd(): void { root.dnd = !root.dnd }
    }

    // всплывающие
    PanelWindow {
        visible: root.popups > 0 && !root.open
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { top: true; right: true }
        margins { top: 5; right: 5 }
        implicitWidth: 400
        implicitHeight: Math.max(1, stack.implicitHeight + 12)
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            radius: Theme.radius
            Column {
                id: stack
                x: 6; y: 6
                width: parent.width - 12
                spacing: 4
                Repeater {
                    model: server.trackedNotifications
                    NotifCard {
                        id: pop
                        required property var modelData
                        property bool expired: false
                        n: modelData
                        width: stack.width
                        visible: !expired
                        Component.onCompleted: {
                            expired = root.dnd && !critical
                            if (!expired) root.popups++
                        }
                        Component.onDestruction: if (!expired) root.popups--
                        Timer {
                            running: !pop.expired
                            interval: pop.critical ? 8000 : pop.n.urgency === NotificationUrgency.Low ? 4000 : 6000
                            onTriggered: {
                                pop.expired = true
                                root.popups--
                                if (pop.n.transient) pop.n.expire()
                            }
                        }
                    }
                }
            }
        }
    }

    // центр уведомлений
    PanelWindow {
        visible: root.open
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { top: true; right: true; bottom: true }
        margins { top: 5; right: 5; bottom: 5 }
        implicitWidth: 380
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            radius: Theme.radius
            ColumnLayout {
                anchors { fill: parent; margins: 8 }
                spacing: 6
                RowLayout {
                    Label { text: "Уведомления"; Layout.fillWidth: true }
                    Btn {
                        text: "Не беспокоить"
                        base: root.dnd ? Theme.active : Theme.surface
                        onClicked: root.dnd = !root.dnd
                    }
                    Btn {
                        text: "Очистить"; base: Theme.surface
                        onClicked: server.trackedNotifications.values.slice().forEach(n => n.dismiss())
                    }
                }
                Repeater {
                    model: Mpris.players
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: media.implicitHeight + 16
                        color: Theme.surface
                        radius: Theme.radius
                        ColumnLayout {
                            id: media
                            anchors { fill: parent; margins: 8 }
                            Label { text: modelData.trackTitle; Layout.fillWidth: true; elide: Text.ElideRight }
                            Label { text: modelData.trackArtist; Layout.fillWidth: true; elide: Text.ElideRight }
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                Btn { text: "⏮"; onClicked: modelData.previous() }
                                Btn { text: modelData.isPlaying ? "⏸" : "▶"; onClicked: modelData.togglePlaying() }
                                Btn { text: "⏭"; onClicked: modelData.next() }
                            }
                        }
                    }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: server.trackedNotifications
                    delegate: NotifCard {
                        required property var modelData
                        n: modelData
                        width: ListView.view.width
                    }
                    Label { anchors.centerIn: parent; visible: root.count === 0; text: "Новых уведомлений нет" }
                }
            }
        }
    }
}
