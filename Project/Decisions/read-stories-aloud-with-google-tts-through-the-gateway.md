---
type: decision
title: read-stories-aloud-with-google-tts-through-the-gateway
project: tomale-rn-v1
status: accepted
date: 2026-12-03
related:
  - "[[IP-03-replace-text-and-voice-models]]"
  - "[[generate-story-images-through-a-cloud-run-gateway-with-xano-callbacks]]"
affects:
  - "[[PRD-Image-Pipeline]]"
  - "[[backend-xano]]"
  - ai_pipeline/create_tts_audio
features:
  - F-read-aloud
---

# Decision: read-stories-aloud-with-google-tts-through-the-gateway

## What we decided

- Read-aloud moves from OpenAI `gpt-4o-mini-tts` (shuts down 06/01/2027) to Google Cloud Text-to-Speech (Chirp 3 HD, en-GB voice chosen by Kyle by ear) on the `eu` endpoint, paid from GCP credits.
- Xano calls a new `/tts` endpoint on the Cloud Run gateway with the same HMAC signature the image pipeline will use; the gateway calls Google with its own service identity (no keys). The MP3 comes back to Xano as base64, like today's flow.
- This is the first gateway piece to go live: GCP Terraform basics and the gateway skeleton must be in production by about 20/12/2026, with read-aloud switched before 06/01/2027.
- Text calls (`gpt-4o-mini`, shuts down 14/01/2027) move to OpenAI `gpt-6-luna` in Xano, as new versioned data_models records plus 2 hard-coded model names. A move to Google through the gateway is backlog, to consider before credits end 30/06/2027.

**Correction (03/12, spec review):** nothing in Xano calls `ai_pipeline/create_tts_audio`; it's the unused prototype from [[PRD-E-Reader]] §5a. Narration (a `page-audio` job per page saving to `instant_story_pages.audio`) isn't built yet and will call the gateway's `/v1/tts` directly. So the 06/01 shutdown breaks nothing live. 20/12 is a target; the hard gate is prod live before the page-audio work and before launch. Also: Xano's `$env.google_serviceAccountKey` (used by the prototype) is a long-lived key; remove it with the prototype and revoke it in Google.

## Why

OpenAI's TTS replacement `gpt-realtime-2.1-mini` isn't supported on `/v1/audio/speech` and needs the Realtime API, which Xano can't run. Google TTS is a plain REST call that reads the text verbatim, keeps data in the EU and is covered by credits. Xano can't authenticate to Google without a long-lived key, so it goes through the gateway. Most of the work (Cloud Run, Terraform, identity, HMAC, logging) was already planned in IP-08 and IP-09; only the endpoint and voice choice are extra.

## Alternatives considered

- A restricted Google API key in Xano: quicker, but a long-lived key against [[use-no-service-account-keys-on-gcp]].
- OpenAI `gpt-audio-mini` through chat completions: REST, but a chat model may not read word for word.
- OpenAI Realtime API: not workable from Xano.

## Trade-offs accepted

- IP-08/IP-09 groundwork is brought forward and has to be production-ready 3–4 weeks earlier.
- A new read-aloud voice (OpenAI `fable` isn't available on Google).
