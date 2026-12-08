# 012 bookshelf and reader: mock-up source

Drawn 08/12 on the Claude Design canvas "Tomale Bookshelf and reader screens (012)" (https://claude.ai/artifact/RMx6wfvjQoq1hncJESyGiB, private to Kyle's account), with the Tomale design system. Portrait boards are 390 wide; landscape boards are 844 × 390 (a typical phone on its side) and 932 × 430 for the spread (a large iPhone). Inline styles are the exact values; map them to theme tokens. `data-props` at the bottom of each file lists the states (the tweaks), and `renderVals()` shows what changes in each. Behaviour that isn't drawn is in the micro-PRD (`.docs/prd/012-bookshelf-reader.md`).

| Board | File | States (`data-props`) |
|---|---|---|
| 1201 Bookshelf: Carry on reading carousel, All stories grid | `Main.dc.html` | `profile`: child (waiting card, four tabs), parent ("Needs your OK" tag, Store tab) · `empty` |
| 1202 Story detail (the 011 cover, now with Read) | `Detail.dc.html` | `profile`: child, parent ("…" menu) · `progress`: new, started ("Carry on reading", page N of 12, Start again), read (ribbon) · `deleteSheet` (parent) |
| 1203 Turn your device | `Rotate.dc.html` | none |
| 1204 Reader cover | `ReaderCover.dc.html` | `resume` ("From page 4") |
| 1205 Single page, with 1207 controls | `PageSingle.dc.html` | `controls` · `readToMe`: off, playing, pending · `sounds` (phonics highlight, to decide) · `readAlong` (sentence highlight, follow-on idea) |
| 1206 Book spread | `PageSpread.dc.html` | `controls` (read to me and turn pages on) |
| 1208 Finished (celebration splash over the last page) | `TheEnd.dc.html` | none |

Notes:
- `<dc-import name="Art" kind="…">` is placeholder art (bear, girl, fox, dragon, robot). In the app: covers and page pictures from the story, character pictures from the character.
- Motion isn't drawn: the Carry on reading carousel is the 008 parallax carousel from the kit (centre cover scales up, neighbours tilt back and fade), All stories fades in with a short stagger, 1208's card springs up with one confetti burst and the Read ribbon stamps onto the cover; the page turn (curl or slide; Reduce Motion: a cross-fade), the controls fading after 4 seconds, the rotating phone on 1203 (Reduce Motion: still), Nothing loops while a child reads.
- Landscape boards keep about 56 points clear at each side for the notch and home indicator.
- Text never sits on a picture: single page puts it in a cream panel beside the picture, the spread on the right-hand page.
- Header bands, the BackButton (48 × 48 white circle), sheets (40% `ink` scrim, no blur) and the tab bar follow 009–011.
