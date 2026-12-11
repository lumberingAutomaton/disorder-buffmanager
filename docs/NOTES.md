# Disorder - Buff Manager: notes

## How it works

- `Buffs.lua`: the data. Per caster class: its buffs by spell name, what else covers each (Greater
  Blessings; Forever's trainers have them, per WhatsTraining's data), whether only one of the caster's own fits on a target (`onePerCaster`, paladins), and the
  order per target class. `ns.Pick` turns that into one member's buttons; `dev/pick_check.lua` tests it.
- `BuffManager.lua`: the buttons. Out of combat it updates on events and every 0.5 s (range, death, the party frame
  style have no handy event). Each visible party frame, standard or raid-style, gets a column to its right, centred on it, one
  secure button per buff, casting by name (highest rank). Dead, offline, out of range, can't be helped,
  or auras unreadable: no column. In a raid the raid frames get
  them instead (`CompactRaidGroup<1-8>.memberUnitFrames`, or `CompactRaidFrame<n>` when shown as one list): a column
  inside the frame at its right edge, since raid frames touch (a row at first; user wanted vertical, 2026-12-07). Pets and main tank targets are skipped.
- Where buffs are hidden (see The game), a "has" column of fainter icons sits left of the buttons, row for row: the
  blessings the member has, from anyone (user, 2026-12-07: two stacks, aligned, no words). Blizzard's
  `CustomAuraContainerTemplate` draws it: one aura slot per blessing, matched by spell ID (`ids` in Buffs.lua), which
  it allows for helpful buffs on group members. The addon never learns what shows, so it can't drop a button for it.
  Slot icons are locked to addons while buffs are hidden, so they're set up only in `initializeFrame`, and columns
  are pooled by their rows. If making one fails, the error is reported once and the buttons go on without it.
  Once the player has blessed someone, both columns go (user, 2026-12-07): in a match this is for buffing before the
  gates open. Buffing on the fly is for raids, where the addon can read buffs out of combat.
- Combat: a state driver hides every button (`[combat] hide; show`); updates wait for combat to end.

## Decisions (user, 2026-12-04)

- Hiding in combat is fine: blessings last an hour on Forever and aren't cast in combat.
- No pets. Party only at first; raid frames added 2026-12-07 (user). Default priority table, best guesses, edited in Buffs.lua.
- A buff on the member from another caster counts as covered. With a paladin's own blessing on them, no buttons.
- Forever removed Blessing of Salvation and Blessing of Light (Nov 2 notes, per fan sites); Oath of Light, a Holy
  talent, took BoL's role. Greater Blessings: left out as buttons.
- Room to grow to other classes' buffs (user: for them it may be whether the target benefits); start with paladin.

## The game

- Aura data can be secret on Forever (`SecretWhenUnitAuraRestricted`); a secret value throws even inside pcall, so
  `issecretvalue` is checked first and that member gets no row. Per the API docs it applies in combat, encounters,
  challenge modes and PvP matches, and `GetAuraDataBySpellName` then returns nothing, which looks like a missing buff
  (user, 2026-12-07, battleground: buttons stayed after buffing). So where `C_Secrets.ShouldSpellAuraBeSecret` says
  the buff is hidden, the addon goes by its own record of who was buffed with its buttons (`blessed`). It can't see
  other casters' buffs there, casts made without the buttons, or a blessing that was dispelled.
- Secure buttons need `useOnKeyDown` false to work on Up clicks (ActionButtonUseKeyDown is on).
- Party frames: `PartyFrame:GetPartyMemberFrame(i)`, or `CompactPartyFrame.memberUnitFrames` when Edit Mode's
  raid-style party frames are on; each has `.unit`.
