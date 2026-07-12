---
name: run-app
description: Build, launch, screenshot, and drive the MossLightTales macOS app (the Metal look prototype), including capturing its window when it opens on another Space and sending synthetic keyboard input.
---

# Running the MossLightTales macOS app

Verified workflow (2026-07-12, macOS 26 / Xcode 26.6). All commands run from the repo root.

## 1. Build

```bash
xcodebuild -project MossLightTales.xcodeproj -scheme MossLightTales \
  -destination 'platform=macOS' -configuration Debug build 2>&1 \
  | grep -E 'error|BUILD'
```

## 2. Launch and find the process

Resolve the built app path from build settings (the DerivedData hash is machine-specific — don't hardcode it):

```bash
APP="$(xcodebuild -project MossLightTales.xcodeproj -scheme MossLightTales \
  -destination 'platform=macOS' -configuration Debug -showBuildSettings 2>/dev/null \
  | awk -F' = ' '/ BUILT_PRODUCTS_DIR/{print $2; exit}')/MossLightTales.app"
open "$APP"
PID=$(pgrep -f 'Debug/MossLightTales.app')
```

Beware a stale Xcode-previews simulator process also named MossLightTales; the
`Debug/MossLightTales.app` pattern avoids matching it.

## 3. Find the window and screenshot it

The window usually reports `onscreen=false` because the terminal/chat app is fullscreen on
another Space — `screencapture -l` still captures it fine. Accessibility/Screen Recording
permission was already granted on this machine.

```bash
swift .claude/skills/run-app/scripts/findwindow.swift   # prints: windowID x y w h
screencapture -x -o -l <windowID> shot.png
```

Always Read the screenshot afterwards — a black frame means the render loop is broken.

## 4. Drive it

Synthetic **keyboard** events via `CGEvent.postToPid` work reliably even when the window is
unfocused on another Space. Synthetic **mouse clicks do not** (coordinate translation to an
unfocused window is unreliable; clicks may focus the window but cast nowhere) — that is why
the app has Space = cast-ahead. Drive with keys only:

```bash
# spec = comma list of key:holdMs; 'pause' just waits.
# keys: w a s d up down left right space
swift .claude/skills/run-app/scripts/sendkeys.swift $PID 'd:800,space:50,pause:600,space:50,pause:2000'
screencapture -x -o -l <windowID> after.png
```

Good verification sequence: walk (trail glow appears), cast twice (teal impact pools),
wait ~5s and screenshot again (glow fades, dithered green moss persists).

## 5. Quit

```bash
osascript -e 'tell application "MossLightTales" to quit'
```

## App controls (for reference)

- WASD / arrows: walk (footsteps leave faint fading linger)
- Left click: cast an ember at the clicked ground point
- Space: cast at the ground just ahead of the wizard
