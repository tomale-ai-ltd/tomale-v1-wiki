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

## Approval and timing (Kyle 14/12)
- Plan approved as drafted; all of it stays in 012 (not a separate slice).
- Tricky words: this stage's only ("or else phase 6 books will be nearly fully interactive").
- `/speckit.specify` and the remaining GCP and Xano work for 012 wait until the 004 image gateway work has shipped. R14b after 005 merges (same contract file); R14 Xano work after Session A (same worker); word-audio claims capped at 15 per worker run.
- Word audio added to the private-files plan (PU-2026-12-10-01); M5 estimate 9–11 days (PU-2026-12-10-06); priority order updated (PU-2026-12-13-01).

## Still to review (Kyle)
- About 48 alternative-spelling grapheme rows (no stage links) to be reviewed in a spreadsheet.
- Data fixes: row 74 "wr" ipa n → r; duplicate "ey" (68, 77); row 85 "qua" examples and ipa; no short "oo" (book) row.

## Prototype result (14/12)
Britfone + alignment to the grapheme table on story 749's 144 distinct words: 76 matched with the current table; 122 after adding about 48 alternative spellings; 11 not in the dictionary (names, places); 11 left as word-only (tricky, irregular such as "shone", two pronunciations such as "with"). Dictionary symbols differ (ɹ, ɐ, ɡ for r, ʌ, g): normalised in code.

## Where it's written
- [[012-bookshelf-reader-micro-prd]]: Show the sounds, Tap to sound out, Sounding out (scope), data, out of scope, risks, estimate 9–11 days.
- [[012-xano-prompts]] R14a–R14i and checks; R11 marked as replaced in part.

## 012 backend test run status (Kyle 13–14/12)
- Step 1 (generation and narration, story 750): pass. Step 2 (tagging): AI tagging rewritten and passed on 749; superseded by R14. Step 3 (detail): parent pass; child check not done (Postman ran as parent).
- Step 10 (regression: reset, folders 1, 3A-NEG, 3–7, 9): pass (Kyle 14/12).
- Not yet run: steps 4–9 (list as child, reading progress, favourites, delete, country, backfills) and Postman folder 10 (not built). To do when 012 resumes after 004.

## Pure-sound test (R14a), 14/12
- Script against the EU TTS endpoint, `en-GB-Chirp3-HD-Autonoe`, 6 sounds (t, p, s, æ, tʃ, ŋ). Lone sounds via `<phoneme>` at rate 1.0 and 0.8, and plain text: all read as letter names ("tee").
- `<phoneme>` does work on words: "dog" with ph="kæt" said "cat".
- Gemini TTS (gemini-2.5-pro-tts, voice Kore) read the text field literally ("a as in ant").
- Sound hidden in a word with held/aspirated IPA (tʰ, pʰ, sː, tʃ, ˈæ, ŋː): some worked, some didn't.
- Kyle: "abysmally bad" for lone sounds; decision: go with recorded clips. Who records is open (Kyle, voice artist, licensed set). Recommended: one voice for all ~50 sounds, not a mix.
- Note in micro-PRD risks: sounds (recorded voice) then word (TTS voice) differ; check in the phone pass; instant custom voice is the fallback.
