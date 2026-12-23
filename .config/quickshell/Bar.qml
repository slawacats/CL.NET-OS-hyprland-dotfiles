import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

PanelWindow {
    id: bar
    property var notifs
    anchors { left: true; top: true; bottom: true }
    margins { left: 5; top: 5; bottom: 5 }
    implicitWidth: 64
    color: "transparent"

    property int cpu: 0
    property var last: [0, 0]
    property int temp: 0
    property string gpu: ""
    property string mem: ""
    property string net: ""
    property string lang: "US"
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bar.sink] }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    // под lua-конфигом Hyprland диспетчеры пишутся иначе
    function go(ws) {
        Hyprland.dispatch(Hyprland.usingLua
            ? `hl.dsp.focus({ workspace = "${ws}" })`
            : `workspace ${ws}`)
    }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "activelayout")
                bar.lang = e.data.includes("Russian") ? "RU" : "US"
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const v = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
            const total = v.reduce((a, b) => a + b), idle = v[3] + v[4]
            const dt = total - bar.last[0]
            if (dt > 0) bar.cpu = Math.round(100 * (1 - (idle - bar.last[1]) / dt))
            bar.last = [total, idle]
        }
    }
    FileView {
        id: cputemp
        path: "/sys/class/hwmon/hwmon0/temp1_input"
        onLoaded: bar.temp = Number(text()) / 1000
    }
    // переиспользуем ваши скрипты от waybar (они отдают JSON)
    component Script: Process {
        property string out: ""
        stdout: StdioCollector {
            onStreamFinished: {
                try { out = JSON.parse(text).text ?? "" } catch (e) { out = "" }
            }
        }
    }
    Script { id: gpuProc; command: ["sh", "-c", "~/.config/waybar/scripts/gpu-temp.sh"]; onOutChanged: bar.gpu = out }
    Script { id: memProc; command: ["sh", "-c", "~/.config/waybar/scripts/memory.sh"]; onOutChanged: bar.mem = out }
    Process {
        id: netProc
        command: ["ip", "route", "show", "default"]
        stdout: StdioCollector {
            onStreamFinished: {
                const dev = text.match(/dev (\S+)/)?.[1]
                bar.net = Theme.icon(!dev ? 0xF05AA : dev.startsWith("wl") ? 0xF05A9 : 0xF0200)
            }
        }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            stat.reload(); cputemp.reload()
            gpuProc.running = true; memProc.running = true; netProc.running = true
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius

        // верх: лаунчер и воркспейсы
        Column {
            anchors { top: parent.top; topMargin: 6; horizontalCenter: parent.horizontalCenter }
            spacing: 2
            Btn {
                text: Theme.icon(0xF313); fg: Theme.blue; size: 24
                onClicked: bar.run("qs ipc call launcher toggle")
            }
            // единый блок: скругление только снаружи, между ячейками линии
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    id: wsList
                    model: Hyprland.workspaces.values.filter(w => w.id > 0)
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool first: index === 0
                        readonly property bool last: index === wsList.count - 1
                        width: 48
                        height: col.implicitHeight + 12
                        topLeftRadius: first ? Theme.radius : 0
                        topRightRadius: topLeftRadius
                        bottomLeftRadius: last ? Theme.radius : 0
                        bottomRightRadius: bottomLeftRadius
                        color: modelData.urgent ? Theme.red : modelData.focused ? Theme.active
                             : hov.containsMouse ? Theme.hover : Theme.surface
                        MouseArea {
                            id: hov
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: bar.go(modelData.id)
                            onWheel: w => bar.go(w.angleDelta.y > 0 ? "e-1" : "e+1")
                        }
                        Column {
                            id: col
                            anchors.centerIn: parent
                            spacing: 3
                            Label { text: modelData.name; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                            Repeater {
                                model: modelData.toplevels
                                IconImage {
                                    required property var modelData
                                    implicitSize: 18
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(
                                        modelData.wayland?.appId ?? "")?.icon ?? "", "application-x-executable")
                                }
                            }
                        }
                        Rectangle {
                            visible: !parent.first
                            width: parent.width
                            height: 2
                            color: Theme.line
                        }
                    }
                }
            }
        }

        // центр: язык, часы, дата
        Column {
            anchors.centerIn: parent
            spacing: 4
            Btn {
                text: bar.lang; size: 12
                anchors.horizontalCenter: parent.horizontalCenter
                onClicked: bar.run("hyprctl switchxkblayout current next")
            }
            Label {
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDateTime(clock.date, "HH:mm:ss")
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Label {
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDateTime(clock.date, "dd.MM.yy")
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        // низ: трей и мониторинг
        ColumnLayout {
            anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
            spacing: 2
            Repeater {
                model: SystemTray.items
                IconImage {
                    id: tray
                    required property var modelData
                    Layout.alignment: Qt.AlignHCenter
                    implicitSize: 16
                    source: modelData.icon
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => {
                            const i = tray.modelData
                            if (i.hasMenu && (m.button === Qt.RightButton || i.onlyMenu)) {
                                const p = tray.mapToItem(null, tray.width, 0)
                                i.display(bar, p.x, p.y)
                            } else i.activate()
                        }
                    }
                }
            }
            component Stat: Btn { Layout.alignment: Qt.AlignHCenter; size: 12 }
            Stat {
                text: Theme.icon(bar.notifs.dnd ? 0xF009B : 0xF009A) + (bar.notifs.count ? " " + bar.notifs.count : "")
                onClicked: m => m.button === Qt.RightButton ? bar.notifs.dnd = !bar.notifs.dnd : bar.notifs.toggle()
            }
            Stat { text: Theme.icon(0xF0EE0) + " " + bar.cpu + "%"; fg: Theme.green; onClicked: bar.run("alacritty -e htop") }
            Stat { text: Theme.icon(0xF050F) + " " + bar.temp + "°"; fg: bar.temp >= 80 ? Theme.red : Theme.blue }
            Stat { text: bar.gpu.trim().replace(/\s+/, " "); visible: text !== ""; fg: Theme.lavender; onClicked: bar.run("nvidia-settings") }
            Stat { text: bar.mem.trim().replace(/\s+/, " "); fg: Theme.yellow; onClicked: bar.run("alacritty -e htop") }
            Stat {
                readonly property var a: bar.sink?.audio
                text: !a ? "--" : a.muted ? Theme.icon(0xF0581) : Theme.icon(0xF057E) + " " + Math.round(a.volume * 100) + "%"
                fg: Theme.pink
                onClicked: m => { if (m.button === Qt.RightButton && a) a.muted = !a.muted; else bar.run("pavucontrol") }
                onScrolled: s => { if (a) a.volume = Math.max(0, Math.min(1, a.volume + s * 0.05)) }
            }
            Stat { text: bar.net; fg: Theme.blue; onClicked: bar.run("nm-connection-editor") }
            Stat {
                readonly property var b: UPower.displayDevice
                visible: b.isLaptopBattery
                text: Theme.icon(UPower.onBattery ? 0xF0079 : 0xF0084) + " " + Math.round(b.percentage * 100) + "%"
                fg: Theme.green
            }
        }
    }
}
