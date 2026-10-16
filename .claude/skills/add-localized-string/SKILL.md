---
name: add-localized-string
description: Add, edit, rename or remove user-facing text in Screen Draw's Copy.strings for all four languages (en, vi, ja, zh-Hans) and read it through Copy("key"). Use this skill whenever adding a label, tooltip, menu item, notification, button title, Preferences/About/InfoView text or shortcut description, or when the user says "translate", "localize", "add text", "change the wording", "add the Japanese/Chinese/Vietnamese version", even if they only give an English or Vietnamese sentence and never mention .strings files.
---

# Adding localized strings to Screen Draw

Every piece of text the user sees lives in the `Copy` table, in four translations:

```
ScreenDrawer/Resources/Copy/en.lproj/Copy.strings       (source of truth)
ScreenDrawer/Resources/Copy/vi.lproj/Copy.strings
ScreenDrawer/Resources/Copy/ja.lproj/Copy.strings
ScreenDrawer/Resources/Copy/zh-Hans.lproj/Copy.strings
```

Code reads them with `Copy("key")` or `Copy("key", arg1, arg2)` (`ScreenDrawer/Resources/Copy/Copy.swift`). When a language is missing a key, macOS shows the raw key (e.g. `settings.foo`) instead of falling back to English, so all four files must always have the same set of keys.

## Workflow

1. **Name the key** as `<area>.<element>[.<detail>]`, lower camelCase within each segment. Reuse the existing prefixes: `info.shortcut.*`, `toolbar.shape.*`, `toolbar.action.*`, `toolbar.color.*`, `statusMenu.*`, `sidebar.*`, `settings.*`, `about.*`, `screenshot.notification.*`, `recording.notification.*`, `renderable.*`, `color.*`, `error.*`. Grep first (`grep -n '"settings\.' .../en.lproj/Copy.strings`) to make sure the key does not exist yet. A duplicate key does not fail the build: the later entry silently overrides the earlier one.

2. **Add it to all four files**, next to the keys of the same group so each file stays readable. The order may differ between files; only the set of keys must match. Syntax: `"key" = "value";`, with the trailing `;`, and `\"` / `\n` escaped.

3. **Translate naturally, matching the existing voice**:
   - en: Title Case for titles and buttons (`Default Color`, `Change…`), sentence case for descriptions.
   - vi: sentence case, reuse existing terms (`Thư mục lưu`, `Tuỳ chọn`, `Ảnh chụp`, `Quay màn hình`, `Nét vẽ`). Keep the "tuỳ/hoà/xoá" spelling the file already uses.
   - ja: short polite form, like the existing strings in `ja.lproj`.
   - zh-Hans: Simplified Chinese characters.
   - The app name is always `Screen Draw` and is never translated. Key labels (`⌘S`, `ESC`, `⌥R`) stay as they are.
   - Use the `…` character for ellipses, not `...`.

4. **Placeholders**: `Copy(key, ...)` takes `String...` and calls `String(format:)`, so use `%@` only. With more than one argument use `%1$@`, `%2$@` so each language can reorder them. All four translations must have the same number of placeholders; a mismatch crashes or prints garbage.

5. **Use it from code**: `label.stringValue = Copy("settings.filenamePrefix")`. Never hard-code UI text in Swift, xib or storyboard. For titles set in a xib/storyboard, assign them again in `viewDidLoad`/`awakeFromNib` with `Copy(...)`.

6. **Check** with the bundled script, from the repo root:
   ```bash
   .claude/skills/add-localized-string/scripts/check_strings.sh
   ```
   It validates syntax with `plutil -lint`, finds duplicate keys inside each file, and keys missing or extra compared to `en`. A non-zero exit code means something still needs fixing.

## Renaming or removing a key

Grep every use (`grep -rn 'Copy("old.key"' ScreenDrawer`), including xib/storyboard files, update the code first, then rename or delete the key in all four files and run the script again.

## Example

User: "add a tooltip for the Undo button on the toolbar"

```
en:      "toolbar.action.undo" = "Undo (⌘Z)";
vi:      "toolbar.action.undo" = "Hoàn tác (⌘Z)";
ja:      "toolbar.action.undo" = "取り消す (⌘Z)";
zh-Hans: "toolbar.action.undo" = "撤销 (⌘Z)";
```

```swift
undoButton.toolTip = Copy("toolbar.action.undo")
```
