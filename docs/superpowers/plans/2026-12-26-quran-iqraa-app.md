# Mushaf Iqraa App Implementation Plan

**Goal:** the app in the spec, built on `quran_lib` v1.2.1.
**Architecture:** `MushafSdk` (interface) hides the SDK; cubits hold settings, library, recitation and downloads, saved in shared_preferences; screens read the cubits.
**Tech Stack:** Flutter 3.50.0, flutter_bloc, just_audio, audio_service, shared_preferences.
**Spec:** ../specs/2026-12-26-quran-iqraa-app-design.md
**Execution:** inline in one session, no commits (the folder is not a git repository).

## Review Focus
- A saved setting from a later or broken version: falls back to the default, never crashes.
- A riwaya that is saved but not available in this SDK: Hafs opens.
- An ayah with no file, or no connection: playing stops with a message, and play tries again.
- A range whose end is before its start: refused with a message.
- A download cut half way: only whole files count as downloaded.

## Tasks
- [x] 1. Project, fonts, theme, strings (`lib/app/`). Check: analyze is clean.
- [x] 2. `lib/mushaf/`: index, settings (JSON round trip, bad JSON, unavailable riwaya), search. Tests: `test/mushaf_test.dart`.
- [x] 3. `lib/library/`: bookmarks, tags, recents, export and import. Tests: `test/library_test.dart`.
- [x] 4. `lib/audio/`: plan with basmala and repeats, engine, cubit, downloads. Tests: `test/audio_plan_test.dart`, `test/recitation_cubit_test.dart`, `test/downloads_test.dart`.
- [x] 5. `lib/screens/`: setup, home, search, reader, mushaf settings with the live preview, audio library, app settings. Tests: `test/screens_test.dart` with `FakeMushafSdk`.
- [x] 6. Run on the phone: every screen in light and dark, playing, repeat, download.
