# 012 bookshelf and reader: mock-up source

Drawn 08/12 on the Claude Design canvas "Tomale Bookshelf and reader screens (012)" (https://claude.ai/artifact/RMx6wfvjQoq1hncJESyGiB, private to Kyle's account), with the Tomale design system. Portrait boards are 390 wide; landscape boards are 844 × 390 (a typical phone on its side) and 932 × 430 for the spread (a large iPhone). Inline styles are the exact values; map them to theme tokens. `data-props` at the bottom of each file lists the states (the tweaks), and `renderVals()` shows what changes in each. Behaviour that isn't drawn is in the micro-PRD (`.docs/prd/012-bookshelf-reader.md`).

| Board | File | States (`data-props`) |
|---|---|---|
| 1201 Bookshelf: Carry on reading carousel, search, sort, filter chips, All stories grid with stars | `Main.dc.html` | `profile`: child (waiting card, four tabs), parent ("Needs your OK" tag, Store tab) · `filter`: All, Favourites, Not read yet · `search` (query "pip") · `empty` |
| 1202 Story detail (the 011 cover, now with Read) | `Detail.dc.html` | `profile`: child, parent ("…" menu) · `progress`: new, started ("Carry on reading", page N of 12, Start again), read (ribbon) · `deleteSheet` (parent) · `favourite` (star) |
| 1203 Pour to read: hint (component with every state) | `Rotate.dc.html` | `stage`: hint, early, mid, full, fallback |
| 1203a Early pour (about 25°) | `Pour1203a.dc.html` | imports `Rotate` with `stage="early"` |
| 1203b Mid pour (about 50°) | `Pour1203b.dc.html` | `stage="mid"` |
| 1203c Full pour: commit (about 85°) | `Pour1203c.dc.html` | `stage="full"` |
| 1203 No-sensor fallback | `Pour1203fallback.dc.html` | `stage="fallback"` (card, sentence and one tap) |
| 1204 Reader cover | `ReaderCover.dc.html` | `resume` ("From page 4") |
| 1205 Single page, with 1207 controls | `PageSingle.dc.html` | `controls` · `readToMe`: off, playing, pending · `sounds` (phonics highlight, to decide) · `readAlong` (sentence highlight, follow-on idea) |
| 1206 Book spread | `PageSpread.dc.html` | `controls` (read to me and turn pages on) |
| 1208 Finished (celebration splash over the last page) | `TheEnd.dc.html` | none |

Notes:
- `<dc-import name="Art" kind="…">` is placeholder art (bear, girl, fox, dragon, robot). In the app: covers and page pictures from the story, character pictures from the character.
- Motion isn't drawn: the Carry on reading carousel is the 008 parallax carousel from the kit (centre cover scales up, neighbours tilt back and fade), All stories fades in with a short stagger, 1208's card springs up with one confetti burst and the Read ribbon stamps onto the cover; the page turn (curl or slide; Reduce Motion: a cross-fade), the controls fading after 4 seconds, the rotating phone on 1203 (Reduce Motion: still), Nothing loops while a child reads.
- Pour to read: the window stays portrait; the liquid surface stays level with the floor and fills toward the side going down (drawn for a turn to the left). Liquid is the Tomale hero gradient (#ff3131 to #ff914d) with a lighter back wave and bubbles, never with text on it. The canvas sticky under 1203 has the commit rule.
- 1203c to 1204 needs no tap: the landscape lock happens under the opaque wash, then the liquid drains down off the new landscape floor over about 500 ms to reveal the cover (settling from 1.04 to 1), with the title and play button fading in about 150 ms behind. Reduce Motion: a 300 ms cross-fade.
- Landscape boards keep about 56 points clear at each side for the notch and home indicator.
- Text never sits on a picture: single page puts it in a cream panel beside the picture, the spread on the right-hand page.
- Header bands, the BackButton (48 × 48 white circle), sheets (40% `ink` scrim, no blur) and the tab bar follow 009–011.
