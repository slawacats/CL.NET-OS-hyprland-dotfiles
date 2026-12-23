import QtQuick

Rectangle {
    id: root
    property alias text: label.text
    property alias fg: label.color
    property alias size: label.font.pixelSize
    property color base: "transparent"
    signal clicked(var mouse)
    signal scrolled(int step)
    implicitWidth: label.implicitWidth + 16
    implicitHeight: label.implicitHeight
    radius: Theme.radius
    color: area.containsMouse ? Theme.surface : base
    Label { id: label; anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => root.clicked(m)
        onWheel: w => root.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }
}
