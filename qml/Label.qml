import QtQuick

Text {
    property int size: 34
    property bool sans: false
    font.family: sans ? "Liberation Sans" : "PT Serif"
    font.pixelSize: size
    textFormat: Text.PlainText
    color: "#111111"
    renderType: Text.NativeRendering
    wrapMode: Text.Wrap
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
