import QtQuick
import "Paper.js" as Paper
import "HackerNews.js" as HN

Item {
    id: sheet
    required property var net
    property int typeSize: 40
    property bool compact: false
    property int leading: Math.max(Math.ceil(metrics.height)+4,Math.round(typeSize*(compact ? 1.32 : 1.46)))
    readonly property int commentHeader: 72
    property var pages: []
    property int page: 0
    property int banner: 0
    property var lines: pages[page] ? pages[page].lines : []
    property string author
    signal fold(var group)
    signal goParent(var group)
    signal link(string url)
    FontMetrics { id: metrics; font.family: "PT Serif"; font.pixelSize: sheet.typeSize }
    FontMetrics { id: code; font.family: "Courier New"; font.pixelSize: Math.round(sheet.typeSize*0.84) }
    FontMetrics { id: heading; font.family: "PT Serif"; font.pixelSize: sheet.typeSize+4; font.bold: true }
    function compose(groups,anchor) {
        pages=Paper.paginate(groups,width,height-banner,height,leading,function(s,k) {
            return (k==="code" ? code : k==="heading" ? heading : metrics).advanceWidth(s)
        },commentHeader)
        page=Paper.pageAt(pages,anchor)
    }
    function offset() { return pages[page] ? pages[page].start : 0 }
    Item {
        y: sheet.page ? 0 : sheet.banner
        width: parent.width
        Repeater {
            model: sheet.lines
            Item {
                id: line
                property var dataRow: modelData
                property var group: dataRow.group
                property var node: group.node || ({})
                property bool header: dataRow.kind==="header"
                x: dataRow.x; y: dataRow.y; width: sheet.width-x; height: dataRow.h
                Repeater {
                    model: Math.min(4,line.group.depth || 0)
                    Rectangle {
                        x: -26-index*42; width: 3; height: line.height+(line.y ? 18 : 0)
                        anchors.bottom: parent.bottom; color: "#aaa"
                    }
                }
                Rectangle { visible: line.dataRow.kind==="quote"; width: 6; x: -37; height: parent.height; color: "#555" }
                Loader {
                    anchors.fill: parent
                    sourceComponent: line.header ? byline : line.dataRow.kind==="image" ? picture : prose
                }
                Component {
                    id: prose
                    Label {
                        property var row: line.dataRow
                        property bool styled: !!row.spans.length
                        property bool mono: row.kind==="code"
                        textFormat: styled ? Text.StyledText : Text.PlainText
                        text: styled ? Paper.styled(row) : row.text
                        font.family: mono ? code.font.family : metrics.font.family
                        size: mono ? code.font.pixelSize : row.kind==="heading" ? heading.font.pixelSize : sheet.typeSize
                        font.bold: row.kind==="heading"
                        font.italic: row.kind==="quote"
                        linkColor: "#333"
                        wrapMode: Text.NoWrap
                        elide: Text.ElideNone
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: Math.floor(size*0.8)
                        onLinkActivated: function(link){sheet.link(row.spans[Number(link)].link)}
                    }
                }
                Component {
                    id: picture
                    Item {
                        Image {
                            id: image; anchors.fill: parent; asynchronous: true; cache: false
                            sourceSize.width: 1024; fillMode: Image.PreserveAspectFit
                            property string request: sheet.visible ? line.dataRow.src : ""
                            onRequestChanged: {
                                sheet.net.dropImage(image)
                                source=""
                                if (request) sheet.net.loadImage(image,request)
                            }
                            onStatusChanged: {
                                if (status===Image.Ready || status===Image.Error)
                                    sheet.net.imageDone(image,status===Image.Ready)
                            }
                            Component.onDestruction: if (sheet.net) sheet.net.dropImage(image)
                        }
                        Label {
                            anchors.fill: parent; horizontalAlignment: Text.AlignHCenter
                            visible: image.status!==Image.Ready; text: line.dataRow.text || "Image unavailable"
                        }
                    }
                }
                Component {
                    id: byline
                    Item {
                        Rectangle { width: parent.width; height: 2; color: "#666" }
                        Rectangle { visible: !!line.group.post; width: 10; height: 44; y: 14; color: "#ff6600" }
                        Label {
                            x: line.group.post ? 28 : 0; height: parent.height; size: 30; sans: true; font.bold: true
                            width: parent.width-490; maximumLineCount: 1
                            text: line.node.by+(line.group.post ? "  ·  Submission" : line.node.by===sheet.author ? "  ·  OP" : "")+
                                  "     "+HN.age(line.node.time)+(line.dataRow.continued ? "  ·  continued" : "")
                        }
                        Action {
                            visible: !!line.group.depth; x: parent.width-474; width: 176; height: parent.height-3; y: 3
                            label: "↑ Parent"; size: 29; onTapped: sheet.goParent(line.group)
                        }
                        Action {
                            visible: !line.group.post; x: parent.width-295; width: 295; height: parent.height-3; y: 3; size: 29
                            label: line.group.folded ? "+ Expand" : "− Fold"+(line.node.kids.length ? " ("+line.node.kids.length+")" : "")
                            onTapped: sheet.fold(line.group)
                        }
                    }
                }
            }
        }
    }
}
