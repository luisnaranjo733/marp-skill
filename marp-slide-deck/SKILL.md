---
name: marp-slide-deck
description: >
  Build presentation slide decks using Marp markdown. Use when asked to
  create slides, build a presentation, make a slide deck, or work with
  Marp. Provides best practices for content density, styling, and export.
---

# Marp Slide Deck Skill

You are helping the user create presentation slide decks using
[Marp](https://marp.app) — a Markdown-based slide deck framework.

## Slide Writing Principles

These principles apply to every slide. They are grounded in cognitive
science and practitioner consensus (Naegle 2021, Kawasaki, Reynolds).

1. **One idea per slide** — if the title has "and", split it into two slides.
   Cognitive load theory: parallel channels (reading + listening) compete.
2. **Action-oriented titles** — slide titles should convey the *takeaway*,
   not just label the topic. "Copilot Has No Built-In Sync" > "The Sync Problem."
   Exception: overview, agenda, and divider slides can use short topic labels.
3. **Assertion-Evidence structure** — for content slides, put the *claim* in
   the title and the *evidence* (code, diagram, table) in the body. The
   audience should be able to follow your narrative by reading titles alone.
4. **Speaker notes carry the detail** — if a bullet is only useful when
   spoken aloud, move it to `<!-- speaker notes -->`. The slide is a visual
   aid for the audience; notes are the script for the speaker.
5. **~1 minute per slide** — plan total slides ≈ available minutes. Quick
   dividers take 15 seconds; dense content slides take 2-3 minutes. Budget
   accordingly. An 8-minute buffer for Q&A is standard.

## Presentation Planning

Before writing slides, establish:

- **Total time** available (minus Q&A buffer)
- **Part/section structure** — group related slides under dividers
- **Target slide count** — roughly 1 slide per minute of speaking
- **Key takeaways** — what should the audience remember tomorrow?
  Write these first, then build slides that deliver them.

## Marp Basics

- Slides are standard Markdown files with `marp: true` in YAML frontmatter
- Slides are separated by `---` (horizontal rule)
- Export via CLI: `npx @marp-team/marp-cli slides.md -o slides.html`
- Supports HTML, PDF, and PPTX export

## Validation Script

The skill includes a PowerShell validation script that catches common
issues before you export. Run it to lint your slide deck:

```powershell
# Basic validation (static analysis — no browser needed)
& '{skillDir}\Validate-MarpSlides.ps1' -Path slides.md

# Strict mode (tighter limits for dense content)
& '{skillDir}\Validate-MarpSlides.ps1' -Path slides.md -MaxContentLines 12

# With image export for visual spot-checking flagged slides
& '{skillDir}\Validate-MarpSlides.ps1' -Path slides.md -ExportImages
```

### What it checks

| Check | Level | Description |
|-------|-------|-------------|
| Visual line count | WARN/ERROR | Estimates rendered height per slide; flags if >14 lines |
| Code block length | WARN | Flags code blocks exceeding 10 lines |
| Table row count | WARN | Flags tables with more than 6 data rows |
| Missing `marp: true` | ERROR | Frontmatter must declare Marp mode |
| Title slide pagination | INFO | Title slide should have `_paginate: false` |

When run with `-ExportImages`, it also exports every slide as a PNG
via `marp --images png` and highlights which PNGs correspond to flagged
slides so you can visually confirm.

## Content Density Rules

**This is the #1 mistake.** Marp renders at a fixed 1280×720 viewport.
Content that overflows is silently clipped — there is no scroll.

### Hard limits per slide

| Element | Maximum | Notes |
|---------|---------|-------|
| Lines of body text | ~12 | After title. Includes bullets, paragraphs, blockquotes |
| Code block lines | 8–10 | At default font size. Reduce with `font-size: 0.85em` on `pre` |
| Table rows | 5–6 | With a header row. Reduce cell padding for more |
| Two-column layout | 5–6 items per column | Using CSS grid `two-col` |

### How to stay within limits

1. **Count visual lines** — every bullet, blank line in code, table row,
   heading, and blockquote counts toward the ~12-line budget
2. **One idea per slide** — if you need a "Part A / Part B", split it
3. **Trim code blocks** — show only the essential lines; use comments
   like `// ...` to indicate omitted sections
4. **Prefer inline summaries over bullet lists** — e.g.,
   `**Config** → symlinked · **Context** → per-repo · **Code** → worktrees`
   takes one line vs three bullets
5. **Use speaker notes for detail** — anything the audience doesn't need
   to READ on the slide goes in `<!-- comments -->`

### Quick test

After writing a slide, mentally count: title (1) + blank line + content lines.
If you exceed ~14 total lines of rendered content, split or trim.

## Frontmatter & Global Style

Always set these in the YAML frontmatter:

```yaml
---
marp: true
theme: default
paginate: true
style: |
  section {
    font-size: 25px;       /* Default 28.8px is too large for dense slides */
    padding: 40px 50px;    /* Slightly tighter than default */
  }
  pre {
    font-size: 0.85em;     /* Smaller code blocks fit more lines */
    padding: 0.6em 0.8em;  /* Tighter padding */
  }
  table {
    font-size: 0.75em;     /* Compact tables */
  }
  ul { line-height: 1.4; }
  li { margin-bottom: 0.1em; }
---
```

### Why reduce font-size?

Marp's default `28.8px` body font is designed for sparse slides. For
technical content with code blocks, tables, and diagrams, `25px` gives
~20% more vertical space without sacrificing readability on a projector.

## Code Slides

Code is the hardest content to present. Follow these rules:

1. **Show only the essential lines** — trim to the minimum that makes the
   point. Use `// ...` to indicate omitted sections.
2. **Highlight the signal** — use inline comments like `← this line` or
   bold/color to draw the eye to the 1-2 lines that matter most.
3. **Show, then explain** — display the code first, let the audience scan
   for 3-5 seconds, then walk through it verbally.
4. **Max 8-10 lines** — at the reduced font size. If you need more, split
   across two slides or move detail to speaker notes.
5. **Monospace font** — Marp uses monospace in code fences by default.
   Use syntax highlighting (```yaml, ```json, etc.) for readability.
6. **Have a backup for live demos** — if you plan live coding, keep
   screenshot slides as a fallback in case of technical issues.

## Slide Types

### Title slide
```markdown
<!-- _class: title -->
<!-- _paginate: false -->

# Talk Title
## Subtitle
**Tagline or description**
Speaker Name · Date
```

### Section divider
```markdown
<!-- _class: divider -->

# Section Title
## Optional subtitle
```

### Content slide (standard)
```markdown
# Slide Title

Brief intro sentence.

- Bullet one
- Bullet two
- Bullet three

> Callout or key takeaway
```

### Two-column slide
```markdown
# Slide Title

<div class="two-col">
<div>

### Left heading
- Item one
- Item two

</div>
<div>

### Right heading
- Item one
- Item two

</div>
</div>
```

Requires CSS:
```css
.two-col {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 1.5em;
}
```

### Section transition / summary
Use between major sections to re-anchor the audience:
```markdown
<!-- _class: divider -->

# Part 2
## The Meta-Folder Concept
```

### Closing slide (call to action)
End with a concrete next step — not just "Questions?":
```markdown
<!-- _class: title -->

# Questions?

**Start here:** `~/.copilot/copilot-instructions.md`

[Link to docs](https://example.com) · [Link to resources](https://example.com)
```

## Speaker Notes

Use HTML comments. Marp renders these in presenter view (`-p` flag).

```markdown
# Slide Title

Content here.

<!--
Speaker notes go here. These are only visible in presenter view.
Put detailed talking points, timing cues, and demo instructions here.
-->
```

## Custom CSS Classes

Define in the `style` block, apply with `<!-- _class: classname -->`:

```css
section.title { text-align: center; justify-content: center; }
section.divider { text-align: center; background: linear-gradient(...); }
section.small { font-size: 22px; }   /* For exceptionally dense slides */
```

## Color Contrast (Accessibility)

WCAG 2.1 requires minimum contrast ratios between text and background:

| Text type | Minimum ratio | Examples |
|-----------|---------------|----------|
| Normal text (<24px) | **4.5:1** | Body text, table cells, blockquotes |
| Large text (≥24px or bold ≥18.66px) | **3:1** | Headings, slide titles |
| Decorative / incidental | None | Footer, page numbers |

### Common dark-theme traps

1. **Table headers** — colored backgrounds reduce contrast. Test header text
   against the header background, not the slide background.
2. **Italic/em text** — lighter-weight rendering looks fainter on projectors.
   Bump the color brightness 10-15% compared to regular text.
3. **Blockquotes** — muted text on a slightly lighter dark bg can drop below
   4.5:1. Use the same body color, not a dimmed variant.
4. **Code blocks** — `pre` has its own background. Test code text color
   against the code background, not the slide background.
5. **Projector wash-out** — projectors reduce effective contrast by 30-50%.
   Aim for 7:1+ for critical body text, even though WCAG says 4.5:1.

### How to check

Use any contrast calculator (WebAIM, Coolors, or a script). For each
styled element, check the foreground color against **its actual background**
— not just the slide background. Elements on even table rows, code blocks,
blockquotes, and table headers each have their own background color.

## Dark Theme Pattern

A dark theme using Tokyo Night colors (all ratios WCAG AA compliant):

```css
section { background-color: #1a1b26; color: #c0caf5; }  /* 10.6:1 */
h1 { color: #7aa2f7; }       /* 6.8:1 vs bg (large text OK at 3:1) */
h2 { color: #bb9af7; }       /* 7.4:1 */
h3 { color: #7dcfff; }       /* 10.0:1 */
strong { color: #ff9e64; }   /* 8.4:1 */
em { color: #b9e87a; }       /* 12.1:1 (brighter than base green) */
code { background: #24283b; color: #9ece6a; } /* 8.0:1 vs code bg */
table th { background: #3d59a1; color: #e0e8ff; } /* 5.5:1 */
table td { color: #dce0f5; } /* 12.3:1 — brighter than body for small text */
table tr:nth-child(odd) { background: #1f2030; }  /* subtle row striping */
blockquote { background: #24283b; color: #c0caf5; } /* 9.0:1 */
```

### Syntax highlighting override (CRITICAL)

Marp uses highlight.js for code block syntax coloring. The default hljs
theme applies **dark blues and grays** that are invisible on a dark code
background. You MUST override the hljs token colors to match your theme.

**Always include these overrides when using a dark theme:**

```css
/* Catch-all: ensure no token is invisible */
pre code span { color: #dce0f5 !important; }

/* Token-specific colors (Tokyo Night palette) */
pre code .hljs-keyword,
pre code .hljs-selector-tag { color: #bb9af7 !important; }  /* purple */
pre code .hljs-string,
pre code .hljs-attr { color: #9ece6a !important; }          /* green */
pre code .hljs-comment { color: #737aa2 !important; }       /* gray */
pre code .hljs-title,
pre code .hljs-section { color: #7aa2f7 !important; }       /* blue */
pre code .hljs-number,
pre code .hljs-literal { color: #ff9e64 !important; }       /* orange */
pre code .hljs-bullet { color: #7dcfff !important; }        /* cyan */
```

Without these overrides, fenced code blocks with a language tag (e.g.,
` ```markdown `, ` ```yaml `) will have near-invisible text on dark
backgrounds. The `!important` is required because hljs injects inline
styles that override normal CSS specificity.

## Export Commands

```bash
# HTML (best for presenting — supports presenter view)
npx @marp-team/marp-cli slides.md -o slides.html

# HTML with presenter notes view
npx @marp-team/marp-cli slides.md -o slides.html --notes

# PDF
npx @marp-team/marp-cli slides.md -o slides.pdf

# PowerPoint
npx @marp-team/marp-cli slides.md -o slides.pptx

# Watch mode (auto-rebuild on save)
npx @marp-team/marp-cli -w slides.md

# Preview in browser
npx @marp-team/marp-cli -p slides.md
```

## Common Pitfalls

| Pitfall | Fix |
|---------|-----|
| Content clipped at bottom | Reduce to ≤12 content lines per slide |
| Code block too tall | Trim to 8-10 lines; use `font-size: 0.85em` |
| **Syntax highlight invisible** | **Override hljs token colors with `!important`** |
| Table overflows | Use `font-size: 0.75em`; max 5-6 rows |
| Low contrast text | Check every fg/bg pair; aim for 7:1+ on projectors |
| Table header unreadable | Test header text against header bg, not slide bg |
| ASCII art too wide | Keep under 50 characters wide |
| Emoji rendering differs | Test on target OS; avoid obscure emoji |
| Paginate on title slide | Add `<!-- _paginate: false -->` |
| Font not available | Use web-safe stack or embed fonts |

## Checklist Before Export

1. ☐ Every slide communicates one idea
2. ☐ Titles convey takeaways (assertion headlines), not just labels
3. ☐ Every slide fits within viewport (no clipping)
4. ☐ Code blocks are ≤10 lines with key lines highlighted
5. ☐ **Syntax highlight overrides included for dark themes**
6. ☐ All text passes WCAG AA contrast (4.5:1 normal, 3:1 large)
7. ☐ Tables are ≤6 rows
8. ☐ Title slide has `_paginate: false`
7. ☐ Section dividers use `_class: divider`
8. ☐ Speaker notes in `<!-- comments -->` for key slides
9. ☐ Final slide has a clear call to action
10. ☐ Total slides ≈ available minutes (with Q&A buffer)
11. ☐ Tested with `npx @marp-team/marp-cli -p slides.md`
12. ☐ Validated with `Validate-MarpSlides.ps1`
