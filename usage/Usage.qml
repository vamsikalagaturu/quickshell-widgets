import QtQuick
import "../common"
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland._GlobalShortcuts

PanelWindow {
    id: win
    visible: false
    color: "transparent"
    anchors.right: true
    anchors.top: true
    margins { top: 12; right: 12 }
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Card {
        id: card
        visible: content.groups.length > 0
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight
        radius: Theme.s(10)

        UsageContent {
            id: content
            anchors.fill: parent
            onCloseRequested: win.visible = false
        }
    }

    MouseArea {
        anchors.fill: parent
        property point last: Qt.point(0, 0)
        onPressed: m => last = Qt.point(m.x, m.y)
        onPositionChanged: m => {
            win.margins.right += (m.x - last.x)
            win.margins.top += (m.y - last.y)
            last = Qt.point(m.x, m.y)
        }
    }

    Timer {
        id: autoHide
        interval: 5000
        repeat: false
        onTriggered: win.visible = false
    }

    // Peek for 5 s when quickshell starts, not on every hot reload of a .qml
    // file: the marker holds the pid of the quickshell that already peeked.
    // (PersistentProperties would be the obvious tool, but in this window it
    // crashes quickshell 0.3.2 at load.)
    function peek() {
        win.visible = true
        autoHide.start()
        peekMarker.setText(String(Quickshell.processId))
    }

    FileView {
        id: peekMarker
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-usage-peeked"
        printErrors: false
        onLoaded: if (peekMarker.text().trim() !== String(Quickshell.processId)) win.peek()
        onLoadFailed: win.peek()
    }

    GlobalShortcut {
        appid: "quickshell"
        name: "toggle-usage"
        description: "Toggle usage widget"
        onPressed: {
            win.visible = !win.visible
            autoHide.stop()
            if (win.visible) {
                content.refresh(true)
                autoHide.start()
            }
        }
    }
}
