# Math Image Renderer

A small Mac app that turns a LaTeX equation into a PNG you can copy or download.

- Type LaTeX math, with or without `$…$` / `\[…\]` around it. Bare multi-line input in the style of Manim's `MathTex` (`a &= b \\ &= c`) also works.
- Background: white (black text), black (white text), or transparent (black or white text).
- **Copy Image** is ⇧⌘C and **Download…** is ⌘S.
- Works offline.

## Build

Requires macOS 14 or later and the Command Line Tools (`xcode-select --install`). Xcode is not needed.

```sh
scripts/build-app.sh
open "build/Math Image Renderer.app"
```

To install it, drag `build/Math Image Renderer.app` into Applications.

To change the icon, edit `scripts/make-icon.swift`, then run this and build again:

```sh
swift scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns
```

## How it works

See [FLOWCHART.md](FLOWCHART.md). Equations are typeset by [MathJax](https://www.mathjax.org) 3.2.2, bundled in `Resources/mathjax` under the Apache 2.0 license.

Font size, resolution, padding and the maximum image size are constants at the top of the script in `Resources/renderer.html`.
