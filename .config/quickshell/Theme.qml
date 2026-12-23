pragma Singleton
import QtQuick
import Quickshell

// Цвета и шрифт из waybar/style.css
Singleton {
    readonly property color bg: "#2c2c2c"
    readonly property color surface: "#424242"
    readonly property color line: "#585858"
    readonly property color active: "#7f7f7f"
    readonly property color hover: "#212121"
    readonly property color text: "#e6e6e6"
    readonly property color blue: "#89b4fa"
    readonly property color green: "#a6e3a1"
    readonly property color lavender: "#cba6f7"
    readonly property color yellow: "#f9e2af"
    readonly property color pink: "#f5c2e7"
    readonly property color red: "#ff7f7f"
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int radius: 6
    function icon(code) { return String.fromCodePoint(code) }
}
