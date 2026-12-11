# Disorder - Buff Manager

A WoW: Forever addon (Classic-era client): small buttons on each party and raid frame for the buffs that member is
missing, best first; click one to cast it on them. Paladin blessings only, for now. Lua, no build step: the game
loads this folder as `Interface/AddOns/Disorder_BuffManager`. One of the Disorder family; its sibling
`../disorder-itemmanager` has the fuller docs on how we work (`docs/WORKING.md`), which apply here too.

## Read first

- `docs/NOTES.md`: how it works, what the game does, decisions in force.
- `docs/TODO.md`: what's next and still open.

## Checks

Run from this folder after every change: `sh dev/check_globals.sh`, `lua dev/pick_check.lua`.
