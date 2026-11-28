# Panel UI contract

Every `icon` field is a Lucide icon name (`"pencil"`, `"wifi"`), drawn by `common/Icon.qml` from `common/icons/<name>.svg`. Copy new icons there from the `lucide-static` package; never use font codepoints.

A section is an Item with `query` (string), `matchCount` (number), `handleKey(event)` (returns bool), `reset()`, and `closeRequested()`. Its implicit height must contain its content; the panel owns the only Flickable. `SectionPage` implements this interface. Set `sectionName` to the sidebar name, `blocks` to an array, and bind service state by rebuilding the array when it changes. It also emits `ensureVisible(item)` for the panel to scroll keyboard selection into view.

Each block has `type`:

- `hero`: `icon`, `title`, `sub`, `chips: [{label, tone}]`.
- `tiles`: `items: [{icon, label, sub, value?, tone?, on, activate?}]` (`value` is a big number at the top right, `tone` warn/danger/ok colours icon and sub, `on` tints the tile as selected); alternatively set block `onActivate(item)`. Optional header like `stats` (`title`, `note`, `action`, `onAction`, `busy` spinner).
- `group`: `title`, `rows`, optional `toggle` (boolean) and `onToggled()`, and/or `action` (link text, shown left of the toggle) with `onAction()`; `actionBusy` dims the link and shows a spinner; `busy` shows the spinner only.
- `stats`: optional header `title`, `note` (`noteTone: "danger"`), `action` + `onAction()`; `items: [{icon, label, value, unit?, sub, level?, active?}]`; level is 0..1 and the bar shows only when it is set.
- `hero` extras: `onToggle()` + `expanded` + `facts` (flat `[label, value, …]`) make a single click expand a two-column detail grid; `onDetails()` opens on double-click; `onBack()` shows a back arrow.
- A `group` with no `title`, `toggle` or `action` has no header line.
- `tabs`: `items: [{id, label, icon?, count?}]`. Blocks with `tab: "<id>"` show only while that tab is selected; blocks without `tab` always show. A query ignores tabs (every pane is searched) and hides the strip. `[` / `]` switch tabs; the section keeps `currentTab`.
- `hero` `button: {label, busy, onClick}` adds a primary button beside the chips. `tiles` header `onSettings()` adds a gear.
- Slider rows with `muted` (bool) get a mute button before the slider (`toggleMute()`, optional `muteIcon`); `m` toggles it.

Repeaters use count models and read `blocks[index]`, so rebuilding `blocks` on every service change updates delegates in place instead of recreating them.
- `thumbs`: `title`, `items: [{name, path, current, activate?}]`; alternatively set block `onActivate(item)`. `path` is a local file path or URL.

Rows accept `id`, `icon`, `title`, `sub`, `active`, `trail` (`value`, `toggle`, `slider`, `chip`, `buttons`, or `none`), `value`, `tone` (`ok`, `warn`, `danger`, or `accent`), `on`, `level` (0..1), and `buttons: [{icon, action}]`. More trails: `field` (inline text input; `value`, `placeholder`, `secret`, `numeric`, `commit(text)` on Enter, Esc cancels), `choice` (‹ `value` ›, cycled by `adjust(delta)`), and `button` (`value` as label, `busy` disables it, click calls `activate`). `subTone: "danger"` colours the subtitle. Optional callbacks are `activate()`, `adjust(delta)` (−1 or +1), `toggle()`, `setLevel(v)`, `button(action)`, and `details()`: a row with `details` opens them on double-click or `e`, and a single click only selects it (its chip/value trail still calls `activate`). A hero with `onDetails` opens them on double-click, or `e` when no row is selected. A hero with `onBack` shows a back arrow at its left. A section emits `scrollToTop()` when it swaps to or from a sub-page. A section emits `dismissRequested()` to close the panel after launching something outside it (a browser tab, a terminal, lock/suspend). A section can set `escapeHandler` (returns true when it consumed Esc, e.g. to leave a sub-page). Callbacks update the service; the section must publish the resulting state in its blocks. Slider keyboard adjustment uses `adjust` when supplied, otherwise `setLevel` in 0.05 increments. Enter/Space toggles toggle rows, otherwise activates the selected item.

Search matches section name, group title, row title/subtitle, and non-group block title/subtitle or item label/name/subtitle. A section or group title match includes its whole contents. Empty groups are hidden. `selectFirstMatch()` lets the panel preserve the first selected result when clearing a search.
