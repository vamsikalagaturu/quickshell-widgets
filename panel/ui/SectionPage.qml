import QtQuick
import "../../common"
Column {
    id: root
    property string sectionName: ""
    property string query: ""
    property var blocks: []
    property int selectedIndex: -1
    property var pendingMatch: null
    signal closeRequested()
    signal dismissRequested()
    signal ensureVisible(var item)
    signal scrollToTop()
    spacing: Theme.s(16)
    function hit(value) { return String(value || "").toLowerCase().indexOf(query.trim().toLowerCase()) >= 0 }
    property string currentTab: ""
    readonly property var tabItems: { var t = blocks.find(b => b.type === "tabs"); return t ? t.items || [] : [] }
    readonly property string activeTab: tabItems.some(i => i.id === currentTab) ? currentTab : tabItems.length ? tabItems[0].id : ""
    function selectTab(id) {
        if (id === activeTab) return
        currentTab = id
        reset()
        scrollToTop()
    }
    function stepTab(delta) {
        if (!tabItems.length) return false
        var i = tabItems.findIndex(t => t.id === activeTab)
        selectTab(tabItems[(i + delta + tabItems.length) % tabItems.length].id)
        return true
    }
    readonly property var filteredBlocks: {
        var q = query.trim()
        var all = !q || hit(sectionName)
        var out = []
        for (var b of blocks) {
            if (b.type === "tabs") {
                if (!q) out.push(Object.assign({}, b, { current: activeTab }))
                continue
            }
            if (!q && b.tab && b.tab !== activeTab) continue
            if (b.type === "group") {
                var rows = (b.rows || []).filter(r => all || hit(b.title) || hit(r.title) || hit(r.sub))
                if (rows.length) out.push(Object.assign({}, b, { rows: rows }))
            } else if (all || hit(b.title) || hit(b.sub) || (b.items || []).some(i => hit(i.label) || hit(i.name) || hit(i.sub))) {
                out.push(b)
            }
        }
        return out
    }
    readonly property var entries: {
        var result = []
        filteredBlocks.forEach((b, bi) => {
            var items = b.type === "group" ? b.rows : (b.type === "tiles" || b.type === "thumbs" || b.type === "tabs" ? b.items : [])
            ;(items || []).forEach((item, ii) => result.push({ block: bi, index: ii, item: item, spec: b }))
        })
        return result
    }
    readonly property int matchCount: query.trim() ? filteredBlocks.reduce((n, b) => n + (b.type === "group" ? b.rows.length : (b.type === "tiles" || b.type === "thumbs" ? (b.items || []).length : 1)), 0) : entries.length
    onFilteredBlocksChanged: { if (selectedIndex >= entries.length) selectedIndex = entries.length - 1 }
    function reset() { selectedIndex = -1 }
    function selectFirstMatch() { pendingMatch = entries.length ? entries[0].item : null }
    onQueryChanged: {
        if (!query && pendingMatch) {
            var match = pendingMatch
            pendingMatch = null
            selectedIndex = entries.findIndex(e => e.item === match)
            Qt.callLater(reveal)
        }
    }
    function isSelected(b, i) { return selectedIndex >= 0 && selectedIndex < entries.length && entries[selectedIndex].block === b && entries[selectedIndex].index === i }
    function select(b, i, item) {
        selectedIndex = entries.findIndex(e => e.block === b && e.index === i)
        if (item) ensureVisible(item)
    }
    function activateItem(block, item) {
        if (block.type === "tabs") selectTab(item.id)
        else if (item.activate) item.activate()
        else if (block.onActivate) block.onActivate(item)
    }
    function selectedTarget() {
        if (selectedIndex < 0 || selectedIndex >= entries.length) return null
        var e = entries[selectedIndex], loader = blockRepeater.itemAt(e.block)
        if (!loader || !loader.item) return null
        return loader.item.itemAt ? loader.item.itemAt(e.index) : loader.item
    }
    function reveal() {
        var target = selectedTarget()
        if (target) ensureVisible(target)
    }
    property var escapeHandler: null
    function handleKey(event) {
        var k = event.key
        if (k === Qt.Key_Escape && escapeHandler && escapeHandler()) return true
        if (event.text === "[" || event.text === "]") return stepTab(event.text === "]" ? 1 : -1)
        if (event.text === "e") {
            var sel = selectedIndex >= 0 && selectedIndex < entries.length ? entries[selectedIndex].item : null
            if (sel && sel.details) { sel.details(); return true }
            var hero = filteredBlocks.find(b => b.type === "hero" && b.onDetails)
            if (!sel && hero) { hero.onDetails(); return true }
        }
        if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Up || k === Qt.Key_K) {
            if (!entries.length) return false
            var d = (k === Qt.Key_Down || k === Qt.Key_J) ? 1 : -1
            selectedIndex = selectedIndex < 0 ? (d > 0 ? 0 : entries.length - 1) : (selectedIndex + d + entries.length) % entries.length
            reveal(); return true
        }
        if (selectedIndex < 0 || selectedIndex >= entries.length) return false
        var e = entries[selectedIndex], item = e.item
        if (k === Qt.Key_Left || k === Qt.Key_H || k === Qt.Key_Right || k === Qt.Key_L) {
            var delta = (k === Qt.Key_Left || k === Qt.Key_H) ? -1 : 1
            if (item.adjust) item.adjust(delta)
            else if (item.trail === "slider" && item.setLevel) item.setLevel(Math.max(0, Math.min(1, (item.level || 0) + delta * 0.05)))
            else return false
            return true
        }
        if (event.text === "m" && item.toggleMute) { item.toggleMute(); return true }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (item.trail === "field") { var row = selectedTarget(); return !!row && row.beginEdit() }
            if (item.trail === "toggle" && item.toggle) item.toggle()
            else if (item.trail === "choice" && item.adjust) item.adjust(1)
            else activateItem(e.spec, item)
            return true
        }
        return false
    }
    Repeater {
        id: blockRepeater
        // A count, not the array: an array model recreates every delegate on each rebuild.
        model: root.filteredBlocks.length
        Loader {
            readonly property var modelData: root.filteredBlocks[index]
            required property int index
            width: root.width
            sourceComponent: ({ group: groupComponent, hero: heroComponent, tiles: tilesComponent, stats: statsComponent, thumbs: thumbsComponent, tabs: tabsComponent })[modelData.type]
        }
    }
    Component { id: groupComponent; Group { b: parent.modelData; blockIndex: parent.index; page: root } }
    Component { id: heroComponent; Hero { b: parent.modelData } }
    Component { id: tilesComponent; Tiles { b: parent.modelData; blockIndex: parent.index; page: root } }
    Component { id: statsComponent; Stats { b: parent.modelData } }
    Component { id: thumbsComponent; Thumbs { b: parent.modelData; blockIndex: parent.index; page: root } }
    Component { id: tabsComponent; Tabs { b: parent.modelData; blockIndex: parent.index; page: root } }
}
