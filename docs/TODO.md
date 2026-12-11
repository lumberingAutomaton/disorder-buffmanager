# Disorder - Buff Manager: TODO

## First in-game test

- Buttons appear beside each party member, in the table's order, and cast on that member.
- Aura reads work, in the open world and in a dungeon (no secret values, no errors).
- Another paladin's blessing hides that button; your own hides the row.
- Hidden in combat, back after.
- Placement and size look right, in both party frame styles. Tune SIZE and GAP (12 and 1 since 2026-12-05, a vertical stack).
- Raid-style frames include you: a row for yourself? Decide.
- Check the spellbook: Kings, Sanctuary, any Greater Blessings on Forever.

## Raid frames (2026-12-07), to test in game

- Buttons appear and fit by group (user, 2026-12-07, as a row). Still to see: the column, the one-list layout.
- Battleground: the buttons go away after buffing (the `blessed` record). A normal raid: aura reads work.

- Battleground: both columns work (user, 2026-12-08: "looked really good"). "Has" filled in for a moment before both
  went; since then a button's cast updates at once instead of after RAID_DELAY. To see: is the flash gone?

## Later

- Other classes' buffs (Buffs.lua entries).
