# Disorder - Buff Manager

Blessing buttons on your party and raid frames for World of Warcraft: Forever. Next to each member is a small
stack of buttons, one for each blessing they're missing, best for their class first. Click one to bless them.
Paladin only, for now.

## How it works

- **One stack per member.** A party frame gets its stack just to its right. A raid frame gets it inside its
  right edge, so the frames can stay touching.
- **Best first.** The order depends on the member's class:

  | Class | Order |
  |---|---|
  | Warrior, Rogue | Might, Kings |
  | Hunter | Might, Kings, Wisdom |
  | Mage, Warlock, Priest | Wisdom, Kings |
  | Druid, Shaman, Paladin | Kings, Wisdom, Might |

  A blessing you don't know yet isn't shown, so Kings appears once you have the talent.
- **Only what's missing.** If another paladin's blessing or a Greater Blessing is already on someone, that
  button goes and they keep it. Once your own blessing is on them, their whole stack goes, since you can only
  have one of your blessings on each person.
- **Only who you can bless.** Members who are out of range, dead or offline get no stack, and neither do pets.
- **Hidden in combat.** Blessings last an hour, so they're for between fights. The buttons come back when combat
  ends.

## In battlegrounds

In battlegrounds, the game hides other players' buffs from addons. There, each stack has a second column of
fainter icons on its left, lined up with it, showing the blessings that member already has. The game draws
these icons itself. When you bless someone with a button, both columns go.

This is meant for buffing before the gates open. Where buffs are hidden, the addon only knows about blessings
you cast with its buttons, so a blessing cast another way, or one that gets dispelled, isn't noticed. Your record
of who you blessed clears after an hour, when that person dies, or after a loading screen.

## Install

Put this folder in `World of Warcraft/_forever_/Interface/AddOns/` and name it `Disorder_BuffManager`. WoW only
loads an addon whose folder name matches its `.toc` file (`Disorder_BuffManager.toc`). With git, clone it from
inside `AddOns` and name the folder at the same time:

    git clone https://github.com/lumberingAutomaton/disorder-buffmanager.git Disorder_BuffManager

A zip from GitHub unpacks as `disorder-buffmanager-main`, so rename it to `Disorder_BuffManager`. It shows as
"Disorder - Buff Manager" in the AddOns list, under Disorder. The first install needs a full restart of the
game.

**Updating:** run `git pull` in that folder, or unpack a new zip over it, then `/reload` in the game.

There are no settings. To change the order, edit `order` in `Buffs.lua`.

## For developers

`docs/NOTES.md` explains how it works, what the game does and the decisions behind it. `docs/TODO.md` lists
what's next and what's still open.

**The files**, in load order: `Buffs.lua` holds the data: each class's buffs, what covers them, their spell
IDs and the order for each target class, plus `ns.Pick`, which turns that into one member's buttons.
`BuffManager.lua` handles the frames: finding them, the secure buttons, the "has" icons and updates.

**Checks** in `dev/` aren't loaded by the game. Run them from the addon folder after every change:
- `sh dev/check_globals.sh` fails on any global that isn't a known WoW API or the addon's own.
- `lua dev/pick_check.lua` tests the order and the covering rules in `ns.Pick`.
