import QtQuick

Item {
    id: bar
    anchors.bottom: parent.bottom
    width: parent.width
    height: 110
    property int page
    property int pages
    property bool more: false
    property bool lastAction: false
    property bool previous: page>0
    property string nextLabel: "Next  ›"
    property string note: ""
    signal turn(int delta)
    Rectangle {
        x: 54; width: parent.width-108; height: 3; color: "#222"
        Rectangle {
            visible: bar.pages>1 && !bar.more
            width: parent.width*(bar.page+1)/Math.max(1,bar.pages); height: 7; color: "#ff6600"
        }
    }
    Action { x: 28; y: 10; width: 258; label: "‹  Previous"; enabled: bar.previous; onTapped: bar.turn(-1) }
    Label {
        x: 290; width: parent.width-580; height: parent.height
        horizontalAlignment: Text.AlignHCenter; size: 30; sans: true; maximumLineCount: 1
        text: (bar.pages ? (bar.page+1)+" / "+(bar.more ? "…" : bar.pages) : "")+
              (bar.note ? (bar.pages ? "     ·     " : "")+bar.note : "")
    }
    Action {
        x: parent.width-286; y: 10; width: 258; label: bar.nextLabel
        enabled: bar.page+1<bar.pages || bar.more || bar.lastAction; onTapped: bar.turn(1)
    }
}
