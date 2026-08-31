# Freewrite for iOS

A SwiftUI port of Freewrite for iPhone.

Same ideas as the mac app: open it and write. A timer keeps the sprint honest. Entries save as plain markdown files, in the same `[UUID]-[date].md` format the mac app uses.

## Extras in this port

- **Privacy blur** — the eye icon blurs your words so people around you cannot read them (Cmd+Shift+B on a hardware keyboard).
- **Writing focus** — the bell icon keeps the screen awake and reads your Focus status. iOS does not let apps switch Do Not Disturb, so the app shows you whether DND is on and how to turn it on.
- **No backspace mode** — blocks the delete key, like the mac app.
- Fonts (Lato, Arial, System, Serif, Random), font sizes, timer durations, light/dark theme, entry history with share and delete, and the same ChatGPT/Claude prompts.

## Build

```bash
cd ios
xcodegen generate   # brew install xcodegen (or open the committed xcodeproj)
xcodebuild -project FreewriteBlur.xcodeproj -scheme FreewriteBlur \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

Requires iOS 17+.
