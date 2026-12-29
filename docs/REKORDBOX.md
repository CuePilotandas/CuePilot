# Rekordbox integration

## Strategy
Integrate through Rekordbox XML import/export only. Never edit Rekordbox's internal database directly.

## Export workflow
1. Select completed tracks or choose all completed tracks.
2. Validate local file paths and supported metadata.
3. Serialize a separate XML export.
4. Validate XML structure and references.
5. Save a timestamped export and retain the prior export.
6. Show the user the output path and import instructions.

## Fields to map where supported
Track title, artist, album, duration, file location, BPM, musical key, memory cues and hot cues/loops where the target XML schema and Rekordbox version support them.

## Safety and compatibility
CuePilot must not overwrite the live Rekordbox collection. Detect probable duplicates and report conflicts. Back up the collection before importing. Test with a small sample and a copy of the collection. Treat cue suggestions as estimates; user review is required. Validate XML behavior against the actual Rekordbox version before declaring compatibility.
