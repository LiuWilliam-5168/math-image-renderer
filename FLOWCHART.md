# Flowchart

```mermaid
flowchart TD
    subgraph Build["scripts/build-app.sh"]
        B1["swift build"] --> B2["Assemble .app: binary, Info.plist,<br/>AppIcon.icns, renderer.html, mathjax/"] --> B3["Ad-hoc codesign"]
    end
    subgraph Icon["Only when the icon changes"]
        I1["scripts/make-icon.swift<br/>draws 10 PNG sizes"] --> I2["iconutil packs them into<br/>Resources/AppIcon.icns"]
    end
    I2 --> B2
    B3 --> Launch["App launches"]

    subgraph UI["ContentView"]
        Editor["LatexEditor<br/>plain text, smart quotes and dashes off"]
        BG["Background picker<br/>white / black / transparent"]
        TC["Text color picker<br/>shown only for transparent"]
        Preview["Preview<br/>checkerboard behind transparent images"]
        Err["Error message<br/>old preview dimmed, export disabled"]
        Hint["'Type an equation above'<br/>export disabled"]
        CopyBtn["Copy Image, ⇧⌘C"]
        SaveBtn["Download…, ⌘S"]
    end

    Launch --> Load["Read saved background and text color<br/>from UserDefaults"] --> Schedule

    Editor -->|"input-method text committed"| Debounce["Wait 200 ms"]
    Debounce --> Schedule
    BG --> Persist["Save choice to UserDefaults"]
    TC --> Persist
    Persist --> Schedule

    subgraph Model["EquationModel"]
        Schedule["Cancel older render, start a new one"] --> Colors{"Background?"}
        Colors -->|white| CW["black text, white fill"]
        Colors -->|black| CB["white text, black fill"]
        Colors -->|transparent| CT["chosen text color, no fill"]
        Stale{"Superseded by<br/>a newer edit?"}
        Stale -->|yes| Drop["Discard result"]
        Stale -->|no| Outcome{"Outcome?"}
    end

    subgraph Swift["EquationRenderer (Swift)"]
        Page{"Page loaded?"}
        Page -->|"no, or web process was killed"| LoadPage["Load renderer.html and MathJax<br/>from the app bundle"] --> Call
        Page -->|yes| Call["callAsyncJavaScript: renderEquation"]
        DPI["Set point size (4 px per pt)<br/>make PNG, TIFF and preview"]
        Failed["Load or draw failure:<br/>generic error message"]
    end
    CW --> Page
    CB --> Page
    CT --> Page
    LoadPage -.->|fails| Failed

    subgraph JS["renderer.html (hidden WKWebView)"]
        Queue["Wait for earlier renders"] --> Strip["Strip enclosing $ $, $$ $$, \[ \], \( \)"]
        Strip --> Blank{"Anything left?"}
        Blank -->|no| REmpty["empty"]
        Blank -->|yes| Align{"Bare & or \\\\ outside<br/>braces and environments?"}
        Align -->|yes| Wrap["Wrap in align*"] --> Tex
        Align -->|no| Tex["texReset, then MathJax tex2svgPromise"]
        Tex --> Defs{"Input defines macros<br/>or uses \require?"}
        Defs -->|yes| Forget["Rebuild MathJax so<br/>definitions do not leak"] --> Valid
        Defs -->|no| Valid{"TeX error in SVG?"}
        Valid -->|yes| RErr["error message"]
        Valid -->|no| Ink{"Anything to draw?"}
        Ink -->|no| REmpty
        Ink -->|yes| Style["Measure, add padding, cap at 16384 px,<br/>apply text color and line styles"]
        Style --> Canvas["Fill background unless transparent,<br/>draw SVG on canvas"] --> RPng["base64 PNG"]
    end
    Call --> Queue
    RPng --> DPI --> Stale
    RErr --> Stale
    REmpty --> Stale
    Failed --> Stale

    Outcome -->|image| Preview
    Outcome -->|invalid| Err
    Outcome -->|empty| Hint

    CopyBtn --> Pending["Wait for pending render"]
    SaveBtn --> Pending
    Pending --> Can{"Valid image?"}
    Can -->|no| Nothing["Do nothing"]
    Can -->|"yes, copy"| Clip["Put PNG and TIFF on clipboard<br/>button shows 'Copied'"]
    Can -->|"yes, download"| Panel["Save dialog<br/>Downloads / equation.png"]
    Panel -->|cancel| Nothing
    Panel -->|save| Write["Write PNG"]
    Write -.->|fails| Alert["Show alert"]
```
