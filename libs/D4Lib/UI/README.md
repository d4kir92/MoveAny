# D4Lib UI

Small, reusable settings UI for D4Lib addons. Every label goes through `D4:TryTrans`,
so any string starting with `LID_` is translated and any other string is used as-is.

## Files

| File | Contains |
| --- | --- |
| `D4UICore.lua` | element list, layout, search filtering, shared helpers |
| `D4UITranslations.lua` | translations the UI itself needs (`LID_SEARCH`) |
| `D4UIWindow.lua` | `D4:CreateUIWindow` |
| `D4UISearch.lua` | `win:AddSearch` |
| `D4UICategory.lua` | `win:AddCategory` |
| `D4UICheckbox.lua` | `win:AddCheckbox` |
| `D4UISlider.lua` | `win:AddSlider` |
| `D4UIDropdown.lua` | `win:AddDropdown` |
| `D4UIEditbox.lua` | `win:AddEditbox` |
| `D4UIColorPicker.lua` | `win:AddColorPicker` |
| `D4UIList.lua` | `win:AddList` |
| `D4UIOrderList.lua` | `win:AddOrderList` |
| `D4UIKeybind.lua` | `win:AddKeybind` |
| `D4UINavigation.lua` | category sidebar (`navigation = true`) |
| `D4UISideTabs.lua` | right-side settings tab rail, addon catalog, `win:AddSideTab` API |
| `D4UISideTabPanels.lua` | built-in side-tab panels (What's New, Info & Help, Diagnostics, Discord & Links, Other Addons) |
| `D4UIWhatsNew.lua` | `D4:CreateUIWhatsNew` |

## Usage

```lua
local win = D4:CreateUIWindow({
    name = "MyAddonWindow",
    title = "LID_MYADDON",
    width = 420,
    height = 520,
})

win:AddCheckbox({
    label = "LID_ALWAYSVISIBLE",
    added = "2026-09-28",
    value = MyAddonDB.alwaysVisible,
    func = function(value) MyAddonDB.alwaysVisible = value end,
})

win:AddSearch()

win:AddSlider({
    label = "LID_SCALE",
    value = MyAddonDB.scale,
    min = 0.5,
    max = 2,
    step = 0.05,
    decimals = 2,
    func = function(value) MyAddonDB.scale = value end,
})

win:AddDropdown({
    label = "LID_FLAGPOSITION",
    value = MyAddonDB.flagPoint,
    choices = {
        {value = "TOPLEFT", label = "LID_TOPLEFT"},
        {value = "TOPRIGHT", label = "LID_TOPRIGHT"},
        {value = "BOTTOMLEFT", label = "LID_BOTTOMLEFT"},
        {value = "BOTTOMRIGHT", label = "LID_BOTTOMRIGHT"},
    },
    func = function(value) MyAddonDB.flagPoint = value end,
})

win:AddEditbox({
    label = "LID_BLOCKWORDS",
    value = MyAddonDB.blockWords,
    func = function(value) MyAddonDB.blockWords = value end,
})

win:AddColorPicker({
    label = "LID_BORDERCOLOR",
    value = {r = 0, g = 0, b = 0, a = 0.4},
    func = function(r, g, b, a) MyAddon:SetBorderColor(r, g, b, a) end,
})

win:Show()
```

## Categories

`win:AddCategory({label = "LID_..."})` starts a collapsible group. Every element
added afterwards belongs to it, is indented, and is hidden while the category is
collapsed. Clicking the header toggles it. Pass `collapsed = true` to start closed.

Pass `level = n` to nest: `level = 1` is top-level, `level = n` attaches to the most
recent category at `level = n - 1`, and its own elements are indented one step further.
Collapsing a category hides everything under it, however deep. Nesting is not capped —
but every step costs `UI.INDENT` of usable width, so three or four levels is the
practical limit.

`sub = true` is the shorthand for `level = 2`.

```lua
win:AddCategory({label = "LID_FLAG"})
win:AddCategory({label = "LID_GROUP", level = 2})
win:AddCheckbox({label = "LID_SHOWFLAG", ...})
win:AddCategory({label = "LID_RAID", level = 3})
win:AddCheckbox({label = "LID_SHOWFLAG", ...})
win:AddCategory({label = "LID_ITEMLEVEL"})
```

A `level` that skips a step falls back to the nearest existing shallower category.

`win:SetCategoryOrder(keys)` re-orders the top-level categories after the window is
built: each `level = 1` category moves together with everything below it, in the order
of the `key`s given; categories missing from `keys` keep their relative order after the
listed ones, and elements added before the first category stay on top. Combine it with
`win:SetElementShown(header, false)` to let users sort and switch off whole categories.

### Remembering the collapsed state

The module keeps the open/closed state in memory only. To persist it, give the
window a pair of callbacks and every category a stable `key`:

```lua
local win = D4:CreateUIWindow({
    ["getCollapsed"] = function(key) return MyAddon:GetCollapsed(key) end,
    ["setCollapsed"] = function(key, collapsed) MyAddon:SetCollapsed(key, collapsed) end,
})
```

`getCollapsed` is asked once while the category is being created; anything other
than `nil` overrides `collapsed`, so a stored value wins over the default while an
unknown key keeps it. `setCollapsed` is called on every click with the new state.

`key` falls back to `search`, and to the translated label if there is no `search`
either — pass it explicitly so the stored state survives a language change.

## Search

`win:AddSearch()` puts a search box into the header, creating the header if there is
none yet. It is not parented to the scroll content, so it stays put while everything
below it scrolls, and it sits outside the inset.

It filters every element that is added **after** it. Elements added before the
search box are never filtered, which is the place for things that must always stay
visible. Matching is case-insensitive against the translated label and against the
element's `search` string, so an internal key stays findable in every locale.

Options: `label` (defaults to `LID_SEARCH`), `maxLetters`, `leftInset`, `rightInset`.
The insets reserve room at either end of the header for buttons of your own.

Search and categories combine: a category is shown when its own label matches or
any of its children match, a category whose own label matches pulls in all of its
children, and while a search is active collapsed categories are shown anyway so a
hit is never hidden behind a closed group.

`win:AddRequirement(frame, requiredFrame)` marks `requiredFrame` (e.g. the checkbox that
enables an option) as required by `frame`. Both are frames an `Add*` call returned. While
a search is active, every shown hit also shows the elements it requires, transitively,
so a dependent option is never found without the switch that turns it on.

`win:AddDependency(frame, isEnabled, depth)` makes `frame` depend on other settings: it is
indented by `depth` steps (default 1) and returned, so the call can wrap an `Add*` call.
`win:UpdateDependencies()` then enables or disables every registered frame from its
`isEnabled()` callback and dims disabled ones to 50 % alpha. Call it after a setting
changes and once before `ResumeLayout`.

## Elements

All `Add*` calls take one options table and return the created frame. Search box,
category header, slider and dropdown stretch to the window width; the checkbox
does not, because it is a fixed box with a label next to it.

Every `Add*` also takes `search`: an extra string the search box matches against,
on top of the translated label. Pass `added = "YYYY-MM-DD"` (or a Unix timestamp)
for every newly introduced setting. D4UI shows a localized `[NEW]` badge for the
first 7 days, including the added date, in light blue before the label. Existing settings without `added` remain
unmarked; invalid dates are also ignored. Date strings are compared with the realm date
(`C_DateAndTime.GetCurrentCalendarTime`), which can lag the local date around midnight,
so a date one day in the future still counts as new; later dates are ignored.

- `AddCheckbox`: `label`, `value`, `func(value, cb)`, `textFunc(cb)`, `onClick(button, cb)`.
  `textFunc` replaces `label` and is re-evaluated by `cb:UpdateLabel()`, which also
  refreshes what the search matches — use it for labels that change at runtime.
  `onClick` adds an invisible click surface spanning the rest of the row next to the
  box; it receives the mouse button, so left and right click can do different things.
  `cb:SetEnabled(false)` greys out the box and that surface together.
  `tooltip = "LID_..."` shows a wrapped, translated tooltip over the box (and the click
  surface). `whatsNew = "LID_..."` is the description shown under the setting in the
  What's New window; `whatsNew = false` keeps the setting out of it.
- `AddSlider`: `label`, `value`, `min`, `max`, `step`, `decimals`, `func(value)`.
  If the translated label contains a format placeholder (`%s`, `%.2f`), the value is
  inserted there; otherwise it is appended as `label: value`.
  The starting value is set before the change handler is installed, so `func` does not
  fire while the window is being built — it is safe to call into frames that do not
  exist yet at that point. `holder.value` holds the value the slider actually took,
  after clamping to `min`/`max` and rounding to `decimals`.
  `holder.slider` is the slider itself, `holder.Low` / `holder.High` are the two range
  labels — set both when you change the range with `SetMinMaxValues` at runtime.
  A small edit box right of the slider (`holder.Box`) shows the current value and takes
  typed input: on Enter or focus loss the number (comma or dot as decimal separator) is
  clamped to the slider's current range, snapped to the nearest `step` counted from `min`,
  rounded to `decimals` and set on the slider, which fires `func` as a drag would.
  Invalid input and Escape restore the current value.
- `AddDropdown`: `label`, `value`, `width`, `choices`, `maxVisible`, `func(value)`.
  `choices` is an ordered array of `{value = ..., label = "LID_..."}`;
  `UI:ChoicesFromMap(map, current)` builds one from a sparse `value → label` table,
  sorted, with `current` appended if the map does not contain it.
  The returned frame has `holder:SetValue(value)` to change the selection without
  firing `func`, `holder:SetEnabled(enabled)` to grey out the control (menu button and
  steppers, or the fallback button) together with its label, and `holder.control` is
  the widget itself.

  Where the client has `SettingsDropdownWithButtonsTemplate` (retail), the dropdown is
  Blizzard's own control from the options panel: a menu button flanked by a left and a
  right stepper that walk `choices` in order and grey out at either end. `width` sizes
  the menu button; the steppers add 70px next to it.

  Everywhere else it falls back to a self-drawn list — the same values and the same
  `func`, just a plain list opened by one button. Lists longer than `maxVisible`
  (12 by default) scroll there instead of growing off-screen.
  `holder:UpdateLabel()` re-translates the label and the selected choice; the
  fallback list re-translates its entries every time it opens.
- `AddEditbox`: `label`, `value`, `func(value, box)`, `maxLetters`, `numeric`.
  The label sits above the box, the box stretches to the window width.
  `func` fires on every actual change of the text, not on every keystroke that leaves
  it unchanged — debounce it yourself if the change is expensive. `maxLetters` defaults
  to 0 (unlimited), `numeric = true` restricts input to digits.
  Escape restores the last value and drops focus, Enter just drops focus.
  The returned frame has `holder:SetValue(value)` to set the text without firing `func`,
  `holder.value` is the current text and `holder.control` is the edit box itself.
- `AddColorPicker`: `label`, `value`, `hasOpacity`, `func(r, g, b, a)`.
  A colour swatch button on the left, the label right next to it — the swatch is built
  like Blizzard's `ColorSwatchTemplate`: a white outer square, a black inner border and
  the colour itself in the middle, drawn with its alpha so a translucent colour reads
  darker than an opaque one.
  `value` is a table and accepts `r`/`g`/`b`/`a`, `R`/`G`/`B`/`A` or `[1]`..`[4]`;
  missing channels default to 1. Clicking opens `ColorPickerFrame` through
  `D4:ShowColorPicker`, and `func` fires on every change the picker reports, already
  corrected for the inverted opacity slider on non-retail clients.
  `hasOpacity = false` pins alpha to 1 and ignores whatever the picker returns for it.
  The returned frame has `holder:SetValue(r, g, b, a)` to change the colour without
  firing `func`, `holder.r` / `holder.g` / `holder.b` / `holder.a` are the current
  channels and `holder.control` is the swatch button itself.

## List

`win:AddList(tab)` adds a table with sortable columns and returns the list frame.
It stretches to the window width like the other stretching elements and grows in
height with its rows, so the window scrolls once there are more rows than fit.

```lua
local list = win:AddList({
    columns = {
        {key = "name", label = "LID_NAME", width = 100, flex = true},
        {key = "level", label = "LID_LEVEL", width = 40, align = "CENTER", descending = true},
        {key = "dungeon1", icon = 525134, headerTooltip = "The Rookery", group = "LID_BESTRUNS", width = 32,
            text = function(row) return row.runs[1] and row.runs[1].level or "" end,
            value = function(row) return row.runs[1] and row.runs[1].score end,
            tooltip = function(tooltip, row) tooltip:AddLine(row.name) end},
    },
    rows = MyAddon:GetCharacters(),
    sortKey = MyAddonDB.sortKey,
    ascending = MyAddonDB.ascending,
    onSort = function(key, ascending) MyAddonDB.sortKey, MyAddonDB.ascending = key, ascending end,
    onClick = function(row, button) end,
})

list:SetRows(MyAddon:GetCharacters())
```

Options: `columns`, `rows`, `rowHeight` (20), `headerHeight` (20), `font`
(`GameFontHighlightSmall`), `fontSize`, `sortKey`, `ascending`, `onSort(key, ascending)`,
`onClick(row, mouseButton)`, `emptyText`, `stickyHeader`, `label`, `search`.

`fontSize` (or `list:SetFontSize(size)` later) overrides the size of every cell, header
and group label. Column widths, `rowHeight`, `headerHeight` and header icons are
treated as values for the size of `font` and scale by `fontSize / size of font`, so a
bigger font gets wider columns instead of truncated text. `nil` keeps the font object
as it is (scale 1). `list:Scaled(value)` applies the same factor, for icon sizes in
your own `text` callbacks.

Each row is a plain table and is passed as-is to the column callbacks. Column fields:

- `key`: identifies the column for sorting; without `text`/`value` the cell shows and
  sorts by `row[key]`.
- `label` and/or `icon` (texture path or file ID, `iconSize` defaults to 16) for the
  header. A truncated label shows itself as tooltip.
- `width` in pixels (60 by default). `flex = true` columns share the width left over
  when the list is wider than the sum of all widths — the window can only grow them,
  never shrink a column below `width`, so give the window a `minWidth` that fits.
- `align`: `LEFT` (default), `CENTER` or `RIGHT`, used for header and cells.
- `text(row)`: the cell text, escape sequences like `|T...|t` and `|c...|r` work.
- `value(row)`: what the column sorts by. Numbers sort before strings, strings compare
  case-insensitively, booleans count as 1/0 and `nil` always ends up last, in both
  directions. Equal values keep the order of the rows passed to `SetRows`.
- `descending = true`: the first click sorts descending (numbers where more is better).
- `sortable = false`: clicking the header does nothing.
- `group`: consecutive columns with the same `group` get one shared label in a second
  header line above them. A table like `{"LID_RAID", "LID_WEEK"}` nests groups: the
  header gets one line per level (the longest path wins), a label spans the adjacent
  columns whose paths match up to that level, and shorter paths stay top aligned.
- `headerTooltip`: a string (translated) or `function(tooltip)` for the header.
- `tooltip(tooltip, row)`: fills `GameTooltip` while the mouse is over that cell. The
  row tracks which column is under the cursor, so there is one frame per row, not per
  cell.

The header row is placed into `win:AddHeader` by default, so it stays visible while
the rows scroll — the list then owns the window header and should not share it with
`AddSearch`. Pass `stickyHeader = false` to draw it inside the list instead.

Methods on the returned list: `SetRows(rows)`, `GetRows()` (in display order),
`SetColumns(columns)`, `SetSort(key, ascending)` (does not fire `onSort`), `GetSort()`,
`Refresh()` (re-reads every cell, e.g. after the row tables changed in place),
`SetFontSize(size)` / `GetFontSize()` and `GetColumnsWidth()` (sum of all column
widths at the current font size -- add 64 for the window width that fits them).

## Order list

`win:AddOrderList(tab)` shows a tree with a checkbox and up/down arrows per entry, e.g.
for column order and visibility.

```lua
win:AddOrderList({
    label = "LID_COLUMNS",
    search = "COLUMNS",
    items = {
        {key = "level", label = "LID_LEVEL"},
        {key = "raid", label = "LID_RAID", children = {
            {key = "lfr", label = "LFR", movable = false},
            {key = "normal", label = "Normal", movable = false},
        }},
    },
    func = function(items, node) SaveOrder(items) end,
})
```

- Entry fields: `key`, `label` (translated), `checked` (default true), `children`,
  `movable = false` (no arrows), `checkable = false` (no checkbox). Extra fields are
  kept untouched.
- The arrows swap an entry with its neighbour inside the same parent; clicking a
  checkbox sets `checked`. Both change the `items` tables **in place** and then call
  `func(items, node)`, so the caller reads the new order straight from the tree.
- Children of an unchecked entry are shown disabled and keep their own state.
- All entry labels are added to the search keywords.
- Methods: `SetItems(items)`, `GetItems()`, `Refresh()`.

## Window

`D4:CreateUIWindow` options: `name`, `title`, `width`, `height`, `parent`, `pTab`,
`templates`, `modern`, `resizable`, `movable`, `minWidth`, `minHeight`, `maxWidth`, `maxHeight`, `onResize`,
`onMove(point, relativePoint, x, y)`, `onClose(win)`, `escClose`, `getCollapsed(key)`,
`setCollapsed(key, collapsed)`. The window is movable (pass `movable = false` to pin it,
e.g. when it is docked to another frame), scrollable and starts hidden. `win:Toggle()`
shows or hides it.

By default the window uses `BasicFrameTemplateWithInset`. With `modern = true` (and no
`templates`), retail and WoW Forever build it from Blizzard's `ButtonFrameTemplate`
(portrait, attic and button bar hidden) instead, so it gets the same nine-slice border
as Blizzard's own panels, including Forever's own frame art; other flavors ignore the
option. `win.TitleText` points to the title in both cases.

ESC closes the window (it is added to `UISpecialFrames`). ESC only calls `Hide()`, so
windows with `onClose` are left out by default; pass `escClose = true` or `false` to override.

Building a long list one `Add*` at a time re-lays out the whole window every time.
Wrap the build in `win:SuspendLayout()` / `win:ResumeLayout()` to do it once at the end.

`win:SetElementShown(frame, shown)` takes the frame an `Add*` call returned and removes
the element from the layout (`shown = false`) or puts it back, without destroying it.
A hidden category also hides everything under it, a hidden element stays hidden while
a search is active and does not pull its category into the search results. Use it for
content that depends on runtime state, e.g. entries that only apply to one mode; the
window re-lays out immediately unless the layout is suspended.

`win:SetLeftShift(px)` moves the inset, header, footer and scroll area `px` to the right
and keeps the frame art where it is, e.g. to leave room for another frame's side tabs
drawn over the window's left edge. With `resizable = "width"`, `minWidth` / `maxWidth`
then apply to the width without the shift; `onResize` still gets the full width.

`win:RefreshLanguage()` re-translates the existing window in place after the addon's
language changed: checkbox, slider, dropdown (label and selected choice), category and
other element labels, the search hint, the new badges and the navigation. Nothing is
rebuilt, so frames keep their styling. Texts the addon set itself (titles, footer
buttons) stay its own job.

## Navigation

`navigation = true` in `D4:CreateUIWindow` adds a sidebar (150px) left of the scroll area
that lists every category header. Clicking an entry scrolls to it; the entry of the
category currently at the top is highlighted while scrolling. Sub-categories are
indented, a category with sub-categories gets a small arrow to fold them in the sidebar,
and categories holding `[NEW]` settings are marked. The sidebar follows the search box
(only matching categories are listed) and can be collapsed with the arrow button in the
header. With `getCollapsed` / `setCollapsed` the collapsed sidebar is stored under
`D4UI_NAVIGATION`, folded sidebar entries under `NAV_<category key>`.

Give a window enough top-level categories for the sidebar to be useful; elements added
before the first category are not reachable from it.

## What's New

`D4:CreateUIWhatsNew(tab)` builds a separate window that lists the settings added since
a date, with their category path, a live copy of each checkbox/slider and the
`whatsNew` description:

```lua
MyAddonDB.whatsNew = MyAddonDB.whatsNew or {}
MyAddon.WhatsNew = D4:CreateUIWhatsNew({
    name = "MyAddonWhatsNew",
    title = "MyAddon",
    db = MyAddonDB.whatsNew,
    since = "2026-11-19",
    getSettings = function() return settingsWindow end,
    addLanguageButton = function(win) return MyAddon:AddLanguageButton(win) end,
})
```

- A setting is listed when its `added` date is `since` or later, it is not hidden and
  it has no `whatsNew = false`. Its id (category path + date + label) goes into
  `db.seen` once shown, so each setting is announced only once.
- `notice:ShowIfNew()` opens the window if unseen settings exist and the user has not
  turned it off (`db.enabled`); call it after login, e.g. a few seconds after
  `PLAYER_ENTERING_WORLD`.
- `notice:AddSettingsCheckbox(win, added)` adds the "Show What's New window" checkbox
  to the settings window; the "Don't show this window again" button unticks it.
- `notice:RefreshLanguage()` re-translates an open window. `addLanguageButton` is
  optional: it receives the new window and returns a function that refreshes the
  button after a language change.

## Resizing

The window is resizable by default (pass `resizable = false` to turn it off) via a
grip in the bottom-right corner, limited by `minWidth` / `minHeight` (300x200 by
default). While dragging, `contentWidth` is recalculated and `Layout` re-runs, so
every stretching widget follows along.

`resizable = "width"` limits the grip to the width, between `minWidth` and `maxWidth`
(0 = no limit). The window keeps its anchors and grows to the right, so a window docked
to another frame with two anchors (e.g. `TOPLEFT` and `BOTTOMLEFT`) keeps its height and
position. `onResize` fires once when the drag ends.

The module does not save the size itself. Pass `onResize = function(width, height)`
and write the values into your own SavedVariables, then feed them back in as
`width` / `height` the next time you create the window.

## Header and footer

`win:AddHeader({height = 24})` and `win:AddFooter({height = 24})` return an empty
frame pinned above resp. below the scroll area. Anchor whatever you like into them —
they are plain frames, the module only positions and sizes them.

Both shrink the scroll area and the inset accordingly, so the sunken panel always
frames only the scrollable part. Calling them again just changes the height.

`height` describes the content row, not the frame: the header is drawn a few pixels
taller than asked and lifted by half of that, so the extra room is split evenly above
and below and anything anchored `LEFT`/`RIGHT` (i.e. vertically centred) stays put
whatever that padding is.

The footer keeps 24px clear on the right so it never sits under the resize grip.

## Scrolling

If the client has `WowScrollBox`, `MinimalScrollBar`, `ScrollUtil` and
`CreateScrollBoxLinearView` (retail 10.0+), the window uses the modern scrollbar
Blizzard uses in its own options panel, and `win.scrollBox` / `win.scrollBar` are set.
Otherwise it falls back to `UIPanelScrollFrameTemplate` and sets `win.scroll`.

Either way the content is a single frame that all widgets are anchored into, so
`win:Layout()` only resizes that frame; `win:UpdateScroll()` afterwards tells the
scroll box to recalculate its range and is a no-op on the fallback path.
