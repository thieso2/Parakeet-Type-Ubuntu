# Streaming Model Research — Accurate Dictation with Live Partials

Date: 2026-08-22. Researched against primary sources (sherpa-onnx docs/repo/releases,
NVIDIA HuggingFace model cards). Complements `01-model-selection.md` (written before the
April/June 2026 model releases) and `03-streaming-and-text-injection.md`.

## The Question

We currently dictate with **Parakeet TDT 0.6B v3** (offline, VAD-segmented): best
accuracy, but no text until the user pauses. The `streaming` profile uses
**Nemotron Speech Streaming EN 0.6B** (the 2026-01-14 export). Question: what is the
best model for **accuracy + live partial display**, given that live partials require a
sherpa-onnx **online (streaming) recognizer**, and the app vendors sherpa-onnx
**1.13.6** (the current latest release, 2026-08-18:
https://github.com/k2-fsa/sherpa-onnx/releases)?

## Headline Finding

Since our January notes, two things changed:

1. **NVIDIA released Parakeet Unified EN 0.6B (2026-04-07)** — a single model jointly
   trained for offline *and* streaming inference, with punctuation + capitalization.
   Its streaming WER at 560 ms latency (6.52% Open-ASR-suite average) is close to
   offline Parakeet TDT accuracy and clearly better than Nemotron Speech Streaming EN
   (7.07% at the same latency).
   Source: https://huggingface.co/nvidia/parakeet-unified-en-0.6b
2. **sherpa-onnx can run it in true online mode.** PR #3575 ("Add buffered RNNT
   streaming path for Parakeet Unified", released in v1.13.2) wires it into the
   standard `OnlineRecognizer` API — i.e. real partial results — selected automatically
   via encoder metadata `streaming_model_type=buffered_nemo_rnnt`. Exported int8
   packages exist for 240/560/1120 ms latency.
   Sources: https://github.com/k2-fsa/sherpa-onnx/pull/3575 ,
   CHANGELOG (1.13.2: #3575, #3602; 1.13.0: #3556):
   https://github.com/k2-fsa/sherpa-onnx/blob/master/CHANGELOG.md

So there *is* now a streaming Parakeet, and our vendored 1.13.6 already supports it.

## Comparison Table

WER figures are the HuggingFace Open-ASR-suite averages (8 English test sets) from each
NVIDIA model card unless noted. Lower is better. "Online in sherpa-onnx" is the gating
fact for live partials.

| Model | Arch | Streaming | Online in sherpa-onnx | WER (avg) | Punct/Caps | Langs | int8 package |
|---|---|---|---|---|---|---|---|
| **Parakeet Unified EN 0.6B** | FastConformer-RNNT, unified offline+streaming | Yes (chunked attention, 160 ms–2.08 s) | **Yes**, since v1.13.2 via buffered RNNT `OnlineRecognizer` path ([PR #3575](https://github.com/k2-fsa/sherpa-onnx/pull/3575)) | offline 5.91% · 1.12 s **6.29%** · 0.56 s **6.52%** · 0.16 s 7.35% ([card](https://huggingface.co/nvidia/parakeet-unified-en-0.6b)) | Yes | EN | ~501 MB, `sherpa-onnx-nemo-parakeet-unified-en-0.6b-int8-streaming-{240,560,1120}ms` ([release](https://github.com/k2-fsa/sherpa-onnx/releases/tag/asr-models), [HF mirror](https://huggingface.co/csukuangfj2/sherpa-onnx-nemo-parakeet-unified-en-0.6b-int8-streaming-560ms)) |
| **Nemotron Speech Streaming EN 0.6B** (updated 2026-03) | Cache-aware FastConformer-RNNT | Yes (native, 80/160/560/1120 ms) | **Yes** — original since [#3044](https://github.com/k2-fsa/sherpa-onnx/blob/master/CHANGELOG.md); updated 2026-04-25 exports since v1.13.0 ([PR #3555](https://github.com/k2-fsa/sherpa-onnx/pull/3555)); greedy-search fix in v1.13.5 (#3785) | 1.12 s 6.93% · 0.56 s **7.07%** · 0.16 s 7.67% · 0.08 s 8.43% ([card](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b)) | Yes | EN | ~464 MB, `sherpa-onnx-nemotron-speech-streaming-en-0.6b-{80,160,560,1120}ms-int8-2026-04-25` ([HF](https://huggingface.co/csukuangfj2/sherpa-onnx-nemotron-speech-streaming-en-0.6b-560ms-int8-2026-04-25)) |
| **Nemotron 3.5 ASR Streaming 0.6B** (2026-06) | Cache-aware FastConformer-RNNT + language-ID prompt | Yes (80/160/320/560/1120 ms) | **Yes**, since v1.13.3 (#3671), re-export in v1.13.5 (#3732) | FLEURS (not Open-ASR-comparable): EN 7.91% @1.12 s; 19-locale avg 8.84% ([card](https://huggingface.co/nvidia/nemotron-3.5-asr-streaming-0.6b)) | Yes | 40 locales | ~475 MB, `sherpa-onnx-nemotron-3.5-asr-streaming-0.6b-{80..1120}ms-int8-2026-06-11` ([docs](https://k2-fsa.github.io/sherpa/onnx/nemo/index.html)) |
| **Parakeet TDT 0.6B v3** (current default) | FastConformer-TDT, offline | No — offline; "streaming" only as chunked offline simulation ([issue #2918](https://github.com/k2-fsa/sherpa-onnx/issues/2918)) | Offline recognizer only | **6.34%** avg; LS clean 1.93 / other 3.59 ([card](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3)) | Yes | 25 | 639 MB (current profile) |
| Parakeet TDT 0.6B v2 | FastConformer-TDT, offline | No | Offline only | **6.05%** avg (Open ASR Leaderboard, [card](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v2)) | Yes | EN | yes |
| FastConformer Hybrid Large Streaming Multi (114M) | Cache-aware FastConformer hybrid RNNT/CTC | Yes (0/80/480/1040 ms) | Yes — `sherpa-onnx-nemo-streaming-fast-conformer-transducer-en-{80,480,1040}ms` ([release](https://github.com/k2-fsa/sherpa-onnx/releases/tag/asr-models)) | LS test-other only: 5.4–7.0% (transducer head, [card](https://huggingface.co/nvidia/stt_en_fastconformer_hybrid_large_streaming_multi)); card does not advertise punct/caps | Not documented | EN | yes (int8 variants per latency) |
| Streaming Zipformer EN (icefall, 2023) | Zipformer transducer | Yes | Yes ([docs](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/index.html)) | older/smaller class; no punctuation or capitalization | No | EN | yes |
| Canary 180M Flash / Canary family | Attention encoder-decoder | No | Offline only ([docs](https://k2-fsa.github.io/sherpa/onnx/nemo/index.html), "Non-streaming Canary models") | n/a here | Yes | 4 | current `laptop` profile |

Notes on comparability: Parakeet Unified and Nemotron EN report the same 8-benchmark
HF suite, so 6.52% vs 7.07% at 560 ms is apples-to-apples. Nemotron 3.5 reports FLEURS
only; on English it is a generalist and is not expected to beat the EN-specialist.
The Open ASR Leaderboard (https://huggingface.co/spaces/hf-audio/open_asr_leaderboard)
is the source of the leaderboard averages quoted in the NVIDIA cards.

## Is there any streaming Parakeet?

Yes — **Parakeet Unified EN 0.6B** is exactly that (one checkpoint, offline
full-attention + streaming chunked-attention, released 2026-04-07). Classic Parakeet
TDT (v2/v3) remains offline-only; sherpa-onnx's "parakeet-tdt-simulate-streaming"
examples are chunked *offline* decoding, not an online recognizer, and the maintainers
confirmed v3 is not for streaming ([issue #2918](https://github.com/k2-fsa/sherpa-onnx/issues/2918)).
The feature request for Unified streaming
([issue #3573](https://github.com/k2-fsa/sherpa-onnx/issues/3573)) was fulfilled by
[PR #3575](https://github.com/k2-fsa/sherpa-onnx/pull/3575).

## The one caveat: buffered vs cache-aware streaming cost

- **Nemotron (EN and 3.5)** are *cache-aware*: each audio frame passes through the
  encoder once; cheapest possible streaming (NVIDIA reports 17x concurrency vs
  buffered approaches — irrelevant to us, but it means low CPU load).
- **Parakeet Unified in sherpa-onnx** uses a *buffered* path: the encoder is re-run
  over a sliding window (fixed 70-frame left context + chunk + right context) per
  step; only center frames are decoded. PR #3575's example shows RTF ~0.52 on a test
  file — real-time, but several times more CPU than cache-aware. On our desktop-class
  hardware (see `01-model-selection.md` philosophy) this should be acceptable, but it
  must be benchmarked before making it the default.

## Recommendation

1. **Add a "streaming-accurate" profile: Parakeet Unified EN 0.6B int8, 560 ms preset**
   (`sherpa-onnx-nemo-parakeet-unified-en-0.6b-int8-streaming-560ms`, HF mirror under
   `csukuangfj2`). 6.52% avg WER with live partials, punctuation and capitalization —
   only ~0.2 pt behind our offline v3 default (6.34%) and ~0.5 pt ahead of Nemotron EN
   at the same latency. If CPU headroom allows, the 1120 ms preset (6.29%) is
   effectively offline-Parakeet accuracy with live partials. Requires sherpa-onnx
   >= 1.13.2; our vendored 1.13.6 qualifies. Benchmark RTF on the target machine first.
2. **Refresh the existing Nemotron streaming profile regardless.** `models.json` still
   points at the superseded `...-int8-2026-01-14` export; NVIDIA shipped an improved
   checkpoint on 2026-03-12 and k2-fsa re-exported it on 2026-04-25 with selectable
   chunk sizes ([issue #3408](https://github.com/k2-fsa/sherpa-onnx/issues/3408),
   [PR #3555](https://github.com/k2-fsa/sherpa-onnx/pull/3555)). Use the 560 ms int8
   2026-04-25 package. Keep it as the low-CPU streaming fallback (cache-aware, ~464 MB,
   7.07%).
3. **Is the two-model compromise still necessary?** Largely no, for English: Parakeet
   Unified alone covers "accurate offline" (5.91% — actually *better* than TDT v3 on
   English) and "live partials" (6.29–6.52%). Keep Parakeet TDT v3 as the default only
   for its 25-language coverage; Unified is English-only. For multilingual *streaming*,
   Nemotron 3.5 (40 locales, supported since 1.13.3) is the only option.
4. **Stay on sherpa-onnx >= 1.13.5** — it carries the greedy-search decoding fix for
   NeMo streaming transducers (#3785) that affects partial-result quality. 1.13.6 is
   current latest, so nothing to do.

## Addendum 2026-08-22: benchmarked on the target machine — recommendation reversed

Measured on the Omarchy laptop (4C/8T Intel, sherpa-onnx 1.13.6, int8, 100 ms chunk
feed, package test wavs):

| Model | Power profile | Threads | RTF |
|---|---|---|---|
| Parakeet Unified 560 ms (buffered) | power-saver (800 MHz) | 8 | **~47–60** |
| Parakeet Unified 560 ms (buffered) | power-saver (800 MHz) | 2 | ~16 |
| Nemotron 560 ms 2026-04-25 (cache-aware) | power-saver (800 MHz) | 8 | ~5 |
| Nemotron 560 ms 2026-04-25 (cache-aware) | performance (~4.1 GHz) | 8 | 1.06 |
| Nemotron 560 ms 2026-04-25 (cache-aware) | performance (~4.1 GHz) | 6 | 0.78 |
| Nemotron 560 ms 2026-04-25 (cache-aware) | performance (~4.1 GHz) | 4 | **0.47** |

Conclusions:

1. **Parakeet Unified's buffered path is unusable on this hardware** — even scaled to
   full clocks it would be RTF ~8–12. Accuracy was flawless (perfect transcript,
   punctuated live partials), but the per-step encoder re-run is far heavier here than
   PR #3575's example suggests. Profile added, tested, and removed the same day.
   Revisit if k2-fsa ships the cache-aware mode (issue #3573).
2. **The refreshed Nemotron 2026-04-25 export is the live-display model.** RTF 0.47 at
   4 threads. The profile now pins `num_threads: 4`: ONNX Runtime is ~2x faster at 4
   threads than 8 on this 4-core/SMT machine (hyperthread contention).
3. **Streaming needs a real power profile.** In power-saver on battery (CPU pinned at
   800 MHz) no 0.6B streaming model keeps up (best case RTF ~2.5). Dictate with the
   streaming profile plugged in or on balanced/performance; the offline desktop
   profile stays the right choice for power-saver.

## What Would Change This

- k2-fsa implements the *cache-aware/chunked* native streaming mode for Parakeet
  Unified (issue #3573 asked for true chunked RNNT with configurable contexts) —
  would remove the buffered-path CPU penalty.
- A Parakeet-Unified-style multilingual release — would obsolete the TDT v3 profile.
- Open ASR Leaderboard entries for Unified-streaming / Nemotron under identical
  conditions — would firm up the cross-model deltas quoted above.
