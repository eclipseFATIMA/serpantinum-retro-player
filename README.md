# Vinyl & Cassette Desk Player

An interactive retro desktop music player for Serpantinum with two switchable widget faces: a **Vinyl Turntable** and a **Cassette Tape Deck** — powered natively by MPRIS and PipeWire audio with zero external dependencies.

## Features

- **Vinyl Turntable (`vinyl`)**:
  - Spinning micro-groove vinyl record with a fixed-space specular light sheen and live circular MPRIS album art center label.
  - Articulated tonearm that smoothly swings onto the groove when playing (tracking song progress across the record) and parks neatly when paused.
  - Click the tonearm or platter to toggle **Play / Pause**.
- **Cassette Deck (`cassette`)**:
  - Classic cassette shell with corner screws, paper label strip, album art thumbnail, and recessed tape window.
  - Dual toothed tape reels that spin while playing, with magnetic tape packs that visibly unwind from the left spool to the right spool as the track progresses.
- **Interactive Controls**:
  - Scroll wheel anywhere over the widget adjusts **Volume (±5%)** or **Seeks (±5s)** (configurable in settings; hold `Shift` to use the alternate action).
  - Clickable seek bar + tactile Previous / Play-Pause / Next buttons (both track info and buttons can be hidden in widget settings for a pure minimalist art piece).
- **Zero Idle CPU**: Animations (`FrameAnimation`) run strictly while music is playing and the widget is visible — zero CPU wakeups when paused or hidden.

## Permissions

- `media`: reads live MPRIS track info, album art, and playback progress, and triggers play/pause, next, previous, and seek.
- `audio`: adjusts default sink volume when scrolling over the widget.

## License

MIT
