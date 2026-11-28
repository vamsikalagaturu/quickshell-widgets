import QtQuick
import "../common"

Item {
    id: content

    implicitWidth: Theme.s(16) + Theme.s(110) + Theme.s(26) + Theme.s(62)
                   + 3 * Theme.s(8) + Theme.s(24)
    implicitHeight: col.implicitHeight + Theme.s(18)

    property string query: ""
    readonly property var groups: UsageService.groups
    readonly property var filteredGroups: {
        var all = !query || "usage".indexOf(query) !== -1
        var result = []
        for (var group of groups) {
            var wholeGroup = all || group.title.toLowerCase().indexOf(query) !== -1
            var rows = group.rows.filter(r => wholeGroup || r.label.toLowerCase().indexOf(query) !== -1)
            if (rows.length) result.push({ title: group.title, rows: rows })
        }
        return result
    }
    readonly property int matchCount: filteredGroups.reduce((count, group) => count + group.rows.length, 0)
    signal closeRequested()

    function handleKey(event) { return false }
    function reset() {}

    function refresh(fresh) { UsageService.refresh(fresh) }

    Column {
        id: col
        anchors.left: parent.left; anchors.leftMargin: Theme.s(12)
        anchors.right: parent.right; anchors.rightMargin: Theme.s(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.s(8)

        Repeater {
            model: content.filteredGroups
            delegate: Column {
                width: col.width
                spacing: Theme.s(5)

                Rectangle {
                    visible: index > 0
                    width: parent.width
                    height: 1
                    color: Theme.line
                }

                Text {
                    text: modelData.title
                    font.family: Theme.mono
                    font.pixelSize: Theme.s(8)
                    font.bold: true
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 1.5
                    color: Theme.muted
                }

                Repeater {
                    model: modelData.rows
                    delegate: Row {
                        width: col.width
                        spacing: Theme.s(8)

                        Text {
                            width: Theme.s(16)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.family: Theme.mono
                            font.pixelSize: Theme.s(9)
                            color: Theme.dim
                        }

                        Rectangle {
                            width: Math.max(0, parent.width - Theme.s(16) - Theme.s(26) - Theme.s(62) - 3 * Theme.s(8))
                            height: Theme.s(5)
                            radius: height / 2
                            color: Theme.surface
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: Math.min(1, (modelData.pct || 0) / 100) * parent.width
                                height: parent.height
                                radius: height / 2
                                color: modelData.pct >= 90 ? Theme.danger : modelData.pct >= 70 ? Theme.warn : Theme.ok
                            }
                        }

                        Text {
                            width: Theme.s(26)
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: modelData.pct + "%"
                            font.family: Theme.mono
                            font.pixelSize: Theme.s(9)
                            font.bold: true
                            color: Theme.text
                        }

                        Text {
                            width: Theme.s(62)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.reset || ""
                            font.family: Theme.mono
                            font.pixelSize: Theme.s(8)
                            color: Theme.muted
                        }
                    }
                }
            }
        }
    }
}
