---
paths:
  - "ScreenDrawer/**/*.swift"
  - "ScreenDrawer/**/*.xib"
  - "ScreenDrawer/**/*.storyboard"
  - "ScreenDrawer/Resources/Copy/**"
---

# Localization

The app ships in four languages: en (source of truth), vi, ja, zh-Hans. The only string table is `ScreenDrawer/Resources/Copy/<lang>.lproj/Copy.strings`.

- Never hard-code user-facing text in Swift, xib or storyboard. Use `Copy("key")` or `Copy("key", arg)`. Log messages (`Log`, `LogError`) and internal keys do not need translating.
- Every new key must exist in all four files. If one file lacks it, users of that language see the raw key instead of text.
- Placeholders are `%@` only (or `%1$@`, `%2$@`), with the same number in all four translations.
- After editing `.strings`, run `.claude/skills/add-localized-string/scripts/check_strings.sh` to check syntax, duplicate keys and missing keys. The full workflow is in the `add-localized-string` skill.
- When adding, changing or removing a shortcut, update both the `info.shortcut.*` strings (the in-app shortcut panel) and the shortcut table in `README.md`.
