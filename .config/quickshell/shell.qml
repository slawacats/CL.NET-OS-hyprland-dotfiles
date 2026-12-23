//@ pragma UseQApplication
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell
    property bool barVisible: true

    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
            visible: shell.barVisible
            notifs: notifications
        }
    }
    Notifications { id: notifications }
    Launcher {}

    IpcHandler {
        target: "bar"
        function toggle(): void { shell.barVisible = !shell.barVisible }
    }
}
