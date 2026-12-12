import QtQuick

Rectangle {
    id: button
    property string label
    property bool selected: false
    property int size: 31
    signal tapped()
    color: selected ? "#161616" : "white"
    height: 92
    Label {
        anchors.fill: parent
        text: button.label; size: button.size; sans: true
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        color: !button.enabled ? "#888888" : button.selected ? "white" : "#151515"
        maximumLineCount: 1
    }
    MouseArea { anchors.fill: parent; onClicked: button.tapped() }
}
