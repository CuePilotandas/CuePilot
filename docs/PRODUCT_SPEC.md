# Product specification

## Goals
CuePilot prepares local music libraries for DJ use and exports reviewed analysis into Rekordbox. The Windows PC does processing; iPhone and web clients control it.

## Core features
- Local audio library and queue.
- Playlist metadata import and matching to local files.
- BPM, key, energy, duration, waveform and structure analysis.
- Suggested memory/hot cues and loop points, always editable.
- Rekordbox XML export after analysis completes, plus export-selected.
- Dashboard for CPU/RAM/disk/GPU where available, jobs, progress, ETA and logs.
- Pause/resume/stop/retry/prioritize controls.
- Manual Windows startup.

## Cue suggestion concepts
Initial suggested cue labels: A first beat, B breakdown, C first drop, D emergency exit/outro, E/F/G vocal loops, H outro loop. The engine should provide confidence/uncertainty and never silently treat guesses as authoritative.

## Clients
- Windows desktop UI: agent lifecycle, queue, library, settings, logs.
- Web dashboard: LAN controller and shareable restricted interface.
- iPhone app: status, queue, library, settings and remote controls.

## Acceptance criteria
- Analysis results persist locally.
- Failed jobs expose useful errors and can be retried.
- User can review/edit cues before export.
- XML export is separate, validated and does not mutate Rekordbox's database.
- Remote access stays disabled until explicitly enabled and secured.
