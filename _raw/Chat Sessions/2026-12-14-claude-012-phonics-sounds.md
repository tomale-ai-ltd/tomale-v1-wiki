---
type: raw
source: claude-chat
date: 2026-12-14
topic: 012 phonics: tagging test results, tap to sound out, word list, accents
---

# 012 phonics: tagging, sounding out and accents (Claude chat, 13–14/12)

## What we found testing R11 (13/12)
- Story 749 (stage 3.2: qu, ch, sh, th, ng; exceptions you, they, all, are, my, her). First AI tagging found only 3 of about 12 target words. The data was fine (all five graphemes reached the model); the model skipped words.
- reasoning_effort "low" needs temperature 1 on gpt-6-luna (temperature 0 is refused).
- Rewrote tag_story_words so code finds candidate words and the model only rules out false matches: all target words found, none wrong (32 words). Published? (Kyle to confirm.)
- Grapheme row 34 "th" now `θ, ð` (Kyle 13/12: Tomale Phonics, like Twinkl and Jolly Phonics, teaches one "th").
- Xano AI failed with "Requires env access to XANOSDK_PROVE_DIFF" (Xano-side fault); worked around by pasting full function code.

## Decisions (Kyle 13–14/12)
1. Tap to sound out is in 012: tapping a highlighted sound word plays each sound in turn, then the whole word; only highlighted words are tappable; a tricky word says the whole word only.
2. Any highlighted sound word sounds out with its real sounds, including sounds the stage hasn't taught.
3. Letter groups light up in turn while their sound plays (inline colour only; no pop-up card).
4. Sound clips are made once with TTS and stored; no live TTS for sounds. Kyle tests pure sounds in the Google console first (R14a gate).
5. Word audio per story (about $0.005 a story), no shared cache.
6. No AI decides sounds: a British pronunciation dictionary (Britfone, MIT; with the CMU dictionary, BSD) matched in code to Tomale's grapheme rows; words without a clean, approved match only say themselves. This also replaces the AI tagging call.
7. Graphemes stay the cornerstone; grapheme rows point at accent-free sound keys (Wells lexical sets for vowels). Launch with Southern British only; per-accent table (`phonics_sound_accent`) and the accent picker are later, as data.
8. Review: Kyle reviews flagged words (about 250–500) and a 50-word spot check once, then pending words every week or two (about 15 minutes). A phonics teacher could review the first list.
9. Accent detection from a parent reading keywords: not reliable; if accents come, a listen-and-pick (bath, bus, car) instead.
10. Kyle approved drafting all of this into 012 (14/12).

## Defaults not yet confirmed by Kyle
- Tricky words from this stage and all earlier ones (so "the" is tricky, not a "th" word).
- About 48 alternative-spelling grapheme rows (no stage links) to be reviewed in a spreadsheet.
- Data fixes: row 74 "wr" ipa n → r; duplicate "ey" (68, 77); row 85 "qua" examples and ipa; no short "oo" (book) row.

## Prototype result (14/12)
Britfone + alignment to the grapheme table on story 749's 144 distinct words: 76 matched with the current table; 122 after adding about 48 alternative spellings; 11 not in the dictionary (names, places); 11 left as word-only (tricky, irregular such as "shone", two pronunciations such as "with"). Dictionary symbols differ (ɹ, ɐ, ɡ for r, ʌ, g): normalised in code.

## Where it's written
- [[012-bookshelf-reader-micro-prd]]: Show the sounds, Tap to sound out, Sounding out (scope), data, out of scope, risks, estimate 9–11 days.
- [[012-xano-prompts]] R14a–R14i and checks; R11 marked as replaced in part.
