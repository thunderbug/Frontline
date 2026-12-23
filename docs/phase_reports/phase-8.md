# Phase 8 — Release preparation

## Status

Technically verified. Owner release review remains open.

## What was built

- Desktop connection menu with host and port fields.
- Persistent mouse, audio and graphics preferences.
- Key binding reset and reconnect handling.
- Linux client and dedicated-server export presets.
- Release smoke suite and server operator documentation.

## Test results

Menu join, leave, rejoin, settings persistence, binding reset and invalid-port validation passed headlessly. Linux export presets are present. Final distribution on a clean machine remains owner review.

## Known problems

The environment lacks the fontconfig library used by Godot's normal font discovery. This does not block headless tests.
