import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// замена wofi
PanelWindow {
    id: win
    visible: false
    implicitWidth: 600
    implicitHeight: 400
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var apps: DesktopEntries.applications.values
        .filter(a => a.name.toLowerCase().includes(input.text.toLowerCase()))
        .sort((a, b) => a.name.localeCompare(b.name))

    function launch(app) { if (app) app.execute(); visible = false }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            win.visible = !win.visible
            input.text = ""
            input.forceActiveFocus()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        border { width: 2; color: Theme.line }
        radius: 10

        Rectangle {
            id: field
            x: 10; y: 10; width: parent.width - 20; height: 34
            color: Theme.surface
            radius: Theme.radius
            TextInput {
                id: input
                anchors { fill: parent; margins: 8 }
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 13
                focus: true
                onTextChanged: list.currentIndex = 0
                onAccepted: win.launch(win.apps[list.currentIndex])
                Keys.onEscapePressed: win.visible = false
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Label { visible: input.text === ""; text: "Введите название программы"; opacity: 0.5 }
            }
        }
        ListView {
            id: list
            anchors { top: field.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 10 }
            clip: true
            model: win.apps
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width
                height: 34
                radius: Theme.radius
                color: ListView.isCurrentItem ? "#458588" : "transparent"
                Row {
                    anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 8 }
                    spacing: 10
                    IconImage { implicitSize: 22; source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                    Label { text: modelData.name }
                }
                MouseArea { anchors.fill: parent; onClicked: win.launch(modelData) }
            }
        }
    }
}
