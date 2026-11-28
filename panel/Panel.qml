import QtQuick
import Quickshell.Io
import "../common"
import "ui" as UI
import "sections" as Sections
import "services/connectivity" as Conn

Popup {
    id: win
    shortcut: "toggle-panel"
    shortcutDescription: "Toggle control panel"
    // Fixed (900x620 at the default 1.5), not Theme.s(): resizing the layer surface on a
    // UI-scale change makes the compositor re-centre and redraw it, which flashes.
    implicitWidth: 1350; implicitHeight: 930
    readonly property var sections: [
        { icon: "layout-dashboard", name: "Overview", hint: "Quick toggles · status", component: overviewComponent },
        { icon: "wifi", name: "Connectivity", hint: "Wi-Fi · wired · Bluetooth", component: connectivityComponent },
        { icon: "volume-2", name: "Volume", hint: "Devices · streams", component: volumeComponent },
        { icon: "monitor", name: "Displays", hint: "Monitors · brightness", component: displaysComponent },
        { icon: "battery-full", name: "Power", hint: "Battery · profile · session", component: powerComponent },
        { icon: "palette", name: "Appearance", hint: "UI scale", component: appearanceComponent },
        { icon: "image", name: "Wallpaper", hint: "Images · backgrounds", component: wallpaperComponent },
        { icon: "gauge", name: "AI Usage", hint: "Codex · Claude", component: usageComponent },
        { icon: "git-branch", name: "GitHub", hint: "Notifications · PRs", component: githubComponent },
        { icon: "server", name: "Ports", hint: "Dev servers · ports", component: portsComponent }
    ]
    property int current: 0
    onCurrentChanged: { flick.cancelFlick(); flick.contentY = 0; cheatsheet = false }
    property int matchRevision: 0
    readonly property string query: input.text.trim().toLowerCase()
    readonly property var visibleSections: {
        var revision = matchRevision, result = []
        for (var i = 0; i < sections.length; i++) {
            var loader = sectionRepeater.itemAt(i)
            if (!query || (i > 0 && loader && loader.item && loader.item.matchCount > 0)) result.push(i)
        }
        return result
    }
    // Warm the scanner while the panel is open, so Connectivity doesn't fill in after it is shown.
    property bool connAcquired: false
    onVisibleChanged: {
        if (visible && !connAcquired) { Conn.ConnectivityService.acquire(); connAcquired = true }
        else if (!visible && connAcquired) { Conn.ConnectivityService.release(); connAcquired = false }
    }
    property bool cheatsheet: false
    readonly property var keyGroups: [
        { title: "Search bar", keys: [
            ["type", "Filter every section"], ["↑ ↓  Ctrl+J/K", "Switch section"], ["Tab", "Go into the section"],
            ["Enter", "Open the first match"], ["Esc", "Clear search, then close"], ["?", "This list (when the search is empty)"] ] },
        { title: "In a section", keys: [
            ["j k  ↑ ↓", "Move between rows"], ["h l  ← →", "Adjust a slider or option"], ["Enter  Space", "Activate, toggle"],
            ["[  ]", "Previous / next tab"], ["e", "Open settings (gear rows)"], ["m", "Mute or unmute (sliders)"],
            ["c", "Copy URL (Ports)"], ["Ctrl+J/K", "Switch section"], ["Esc", "Back, then to the search bar"] ] }
    ]
    function open() {
        input.text = ""; cheatsheet = false
        for (var i = 0; i < sections.length; i++) { var loader = sectionRepeater.itemAt(i); if (loader && loader.item) loader.item.reset() }
        visible = true; input.forceActiveFocus()
    }
    IpcHandler {
        target: "panel"
        function toggle(section: string): void {
            var i = win.sections.findIndex(s => s.name.toLowerCase().indexOf(section.toLowerCase()) >= 0)
            if (i < 0) i = 0
            if (win.visible && win.current === i) { win.close(); return }
            if (!win.visible) win.open()
            win.current = i
        }
    }
    function switchSection(delta) {
        var list = visibleSections
        if (!list.length) return
        var pos = list.indexOf(current)
        current = list[pos < 0 ? 0 : (pos + delta + list.length) % list.length]
    }
    function enterContent(clearQuery) {
        if (!visibleSections.length) return
        if (clearQuery) {
            current = visibleSections[0]
            var matchLoader = sectionRepeater.itemAt(current)
            if (matchLoader && matchLoader.item && matchLoader.item.selectFirstMatch) matchLoader.item.selectFirstMatch()
            input.text = ""
        }
        else if (visibleSections.indexOf(current) < 0) current = visibleSections[0]
        contentFocus.forceActiveFocus()
        var loader = sectionRepeater.itemAt(current)
        if (loader && loader.item && loader.item.selectedIndex !== undefined && loader.item.selectedIndex < 0)
            loader.item.handleKey({ key: Qt.Key_Down })
    }
    Component { id: overviewComponent; Sections.OverviewSection {} }
    Component { id: connectivityComponent; Sections.ConnectivitySection {} }
    Component { id: volumeComponent; Sections.VolumeSection {} }
    Component { id: displaysComponent; Sections.DisplaysSection {} }
    Component { id: powerComponent; Sections.PowerSection {} }
    Component { id: appearanceComponent; Sections.AppearanceSection {} }
    Component { id: wallpaperComponent; Sections.WallpaperSection {} }
    Component { id: usageComponent; Sections.UsageSection {} }
    Component { id: githubComponent; Sections.GithubSection {} }
    Component { id: portsComponent; Sections.PortsSection {} }
    Card {
        anchors.fill: parent
        Item {
            anchors.fill: parent; anchors.margins: Theme.s(14)
            Rectangle {
                id: search
                anchors.left: parent.left; anchors.right: parent.right; height: Theme.s(40); radius: Theme.s(12); color: Theme.surface
                border.width: Theme.s(1); border.color: input.activeFocus ? Qt.alpha(Theme.accent, 0.6) : "transparent"
                Icon { id: glass; x: Theme.s(14); anchors.verticalCenter: parent.verticalCenter; name: "search"; size: Theme.s(15) }
                UI.IconButton {
                    id: keysButton
                    anchors.right: parent.right; anchors.rightMargin: Theme.s(6); anchors.verticalCenter: parent.verticalCenter
                    icon: "keyboard"; tint: win.cheatsheet ? Theme.accent : Theme.muted
                    onClicked: win.cheatsheet = !win.cheatsheet
                }
                TextInput {
                    id: input
                    anchors.left: glass.right; anchors.leftMargin: Theme.s(10); anchors.right: keysButton.left; anchors.rightMargin: Theme.s(8); anchors.verticalCenter: parent.verticalCenter
                    focus: true; font.pixelSize: Theme.s(12); color: Theme.text; selectionColor: Theme.accentDim
                    Text { visible: !input.text; text: "Search settings, devices, networks…"; font: input.font; color: Theme.muted }
                    Keys.onPressed: event => {
                        var ctrl = event.modifiers & Qt.ControlModifier
                        if (event.text === "?" && !input.text) win.cheatsheet = !win.cheatsheet
                        else if (event.key === Qt.Key_Escape && win.cheatsheet) win.cheatsheet = false
                        else if (event.key === Qt.Key_Escape) { if (input.text) input.text = ""; else win.close() }
                        else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J)) win.switchSection(1)
                        else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K)) win.switchSection(-1)
                        else if (event.key === Qt.Key_Tab) win.enterContent(false)
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.enterContent(!!win.query)
                        else return
                        event.accepted = true
                    }
                }
            }
            Column {
                id: sidebar
                width: Theme.s(200); anchors.top: search.bottom; anchors.topMargin: Theme.s(14); anchors.bottom: parent.bottom; spacing: Theme.s(4)
                Repeater { model: win.sections
                    Rectangle {
                        required property var modelData
                        required property int index
                        visible: win.visibleSections.indexOf(index) >= 0; width: sidebar.width; height: visible ? Theme.s(44) : 0; radius: Theme.s(10)
                        color: !win.query && index === win.current ? Theme.surfaceAlt : "transparent"
                        Icon { id: sideIcon; x: Theme.s(12); anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; color: !win.query && index === win.current ? Theme.accent : Theme.muted }
                        Column { anchors.left: sideIcon.right; anchors.leftMargin: Theme.s(12); anchors.verticalCenter: parent.verticalCenter
                            Text { text: modelData.name; font.pixelSize: Theme.s(12); color: Theme.text }
                            Text { text: modelData.hint; font.pixelSize: Theme.s(9); color: Theme.muted }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { input.text = ""; win.current = index } }
                    }
                }
            }
            Flickable {
                id: flick
                anchors.left: sidebar.right; anchors.leftMargin: Theme.s(18); anchors.right: parent.right; anchors.top: sidebar.top; anchors.bottom: parent.bottom
                clip: true; contentWidth: width; contentHeight: body.height; boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                // Flickable moves touchpad pixelDelta 1:1 with no scale knob; content here is drawn Theme.scale larger.
                WheelHandler {
                    acceptedDevices: PointerDevice.TouchPad
                    onWheel: event => {
                        var max = Math.max(0, flick.contentHeight - flick.height)
                        flick.contentY = Math.max(0, Math.min(max, flick.contentY - event.pixelDelta.y * Theme.scale * 2))
                    }
                }
                Item {
                    id: contentFocus
                    objectName: "panelKeys"
                    width: flick.width - Theme.s(22); height: body.height
                    Keys.onPressed: event => {
                        var ctrl = event.modifiers & Qt.ControlModifier
                        var loader = sectionRepeater.itemAt(win.current)
                        if (event.text === "?" || (win.cheatsheet && event.key === Qt.Key_Escape)) { win.cheatsheet = !win.cheatsheet; event.accepted = true }
                        else if (ctrl && event.key === Qt.Key_J) { win.switchSection(1); event.accepted = true }
                        else if (ctrl && event.key === Qt.Key_K) { win.switchSection(-1); event.accepted = true }
                        else if (loader && loader.item && loader.item.handleKey(event)) event.accepted = true
                        else if (event.key === Qt.Key_Escape) { input.forceActiveFocus(); event.accepted = true }
                    }
                    Column {
                        id: body
                        width: parent.width; spacing: Theme.s(16)
                        UI.SectionTitle { visible: !!win.query; b: ({ title: "Results for “" + input.text.trim() + "”" }) }
                        Text { visible: !!win.query && !win.visibleSections.length; text: "Nothing matches."; font.pixelSize: Theme.s(12); color: Theme.muted }
                        Repeater {
                            id: sectionRepeater
                            model: win.sections
                            Column {
                                id: section
                                required property var modelData
                                required property int index
                                readonly property bool shown: win.query ? win.visibleSections.indexOf(index) >= 0 : index === win.current
                                visible: shown && win.visible; width: body.width; height: shown ? implicitHeight : 0; spacing: Theme.s(16)
                                property alias item: sectionLoader.item
                                UI.SectionTitle { b: ({ title: section.modelData.name }) }
                                Loader {
                                    id: sectionLoader
                                    width: parent.width; sourceComponent: section.modelData.component
                                    onLoaded: { item.query = Qt.binding(() => win.query); win.matchRevision++ }
                                    Connections {
                                        target: sectionLoader.item; ignoreUnknownSignals: true
                                        function onCloseRequested() { input.forceActiveFocus() }
                                        function onDismissRequested() { win.close() }
                                        function onMatchCountChanged() { win.matchRevision++ }
                                        function onScrollToTop() { flick.contentY = 0 }
                                        function onEnsureVisible(item) {
                                            var p = item.mapToItem(contentFocus, 0, 0)
                                            if (p.y < flick.contentY) flick.contentY = p.y
                                            else if (p.y + item.height > flick.contentY + flick.height) flick.contentY = Math.min(flick.contentHeight - flick.height, p.y + item.height - flick.height)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            ScrollTrack { anchors.top: flick.top; anchors.bottom: flick.bottom; anchors.right: flick.right; flick: flick }
            Rectangle {
                visible: win.cheatsheet
                anchors.fill: flick
                radius: Theme.s(12); color: Theme.bg
                MouseArea { anchors.fill: parent }
                Column {
                    anchors.fill: parent; anchors.margins: Theme.s(4)
                    spacing: Theme.s(16)
                    Item {
                        width: parent.width; height: Theme.s(30)
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Keyboard"; font.pixelSize: Theme.s(16); font.bold: true; color: Theme.text }
                        UI.IconButton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; icon: "x"; onClicked: win.cheatsheet = false }
                    }
                    Repeater {
                        model: win.keyGroups
                        Column {
                            required property var modelData
                            width: parent.width; spacing: Theme.s(8)
                            Text { text: modelData.title.toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted }
                            Rectangle {
                                width: parent.width; height: keyGrid.height + Theme.s(20); radius: Theme.s(12); color: Theme.surface
                                Grid {
                                    id: keyGrid
                                    x: Theme.s(14); y: Theme.s(10); width: parent.width - Theme.s(28)
                                    columns: 2; columnSpacing: Theme.s(16); rowSpacing: Theme.s(8)
                                    Repeater {
                                        model: modelData.keys.length * 2
                                        Text {
                                            required property int index
                                            readonly property var pair: modelData.keys[Math.floor(index / 2)]
                                            width: index % 2 === 0 ? Theme.s(130) : keyGrid.width - Theme.s(130) - keyGrid.columnSpacing
                                            text: pair[index % 2]
                                            font.family: index % 2 === 0 ? Theme.mono : font.family
                                            font.pixelSize: Theme.s(11)
                                            color: index % 2 === 0 ? Theme.accent : Theme.dim
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
