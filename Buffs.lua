-- Buffs: what each class can hand out, and in what order each class of target wants it. Pure data;
-- BuffManager.lua reads it. A class with no entry here gets no buttons.
--
-- spells: every buff the class gives, by its spell name. A spell the player doesn't have in their spellbook
--   is skipped, so a talent like Kings only shows once taken.
-- covers: other buffs that count as that one already being on the target (Greater Blessings).
-- ids: every rank's spell ID, and those of what covers it. Only for the "has" icons, shown where the game hides
--   buffs from addons: the game matches those by ID, not by name.
-- onePerCaster: only one of the caster's own buffs from this list fits on a target at a time; casting another
--   replaces it (paladin blessings). If the target has any of the player's own, it gets no buttons.
-- order: per target class, best first. A target class not listed uses `default`.

local ADDON, ns = ...

local MIGHT, WISDOM, KINGS = "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings"

ns.BUFFS = {
	PALADIN = {
		spells = { MIGHT, WISDOM, KINGS },
		covers = {
			[MIGHT] = { "Greater Blessing of Might" },
			[WISDOM] = { "Greater Blessing of Wisdom" },
			[KINGS] = { "Greater Blessing of Kings" },
		},
		ids = { -- as in Classic; WhatsTraining's Forever trainer list has them too, bar the last rank (a book)
			[MIGHT] = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 },
			[WISDOM] = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 },
			[KINGS] = { 20217, 25898 },
		},
		onePerCaster = true,
		order = {
			WARRIOR = { MIGHT, KINGS },
			ROGUE = { MIGHT, KINGS },
			HUNTER = { MIGHT, KINGS, WISDOM },
			MAGE = { WISDOM, KINGS },
			WARLOCK = { WISDOM, KINGS },
			PRIEST = { WISDOM, KINGS },
			DRUID = { KINGS, WISDOM, MIGHT },
			SHAMAN = { KINGS, WISDOM, MIGHT },
			PALADIN = { KINGS, WISDOM, MIGHT },
			default = { KINGS, WISDOM, MIGHT },
		},
	},
}

-- The buffs one target should be offered, best first. Pure, so dev/pick_check.lua can test it.
--   set: the caster class's entry above. targetClass: e.g. "MAGE".
--   known(name): the player has this spell.
--   onTarget(name): nil if the buff isn't on the target, "mine" if the player's, "other" if someone else's,
--   "unknown" if the game hides it.
-- Returns the list, or nil when the target's buffs can't be read (show nothing for them).
function ns.Pick(set, targetClass, known, onTarget)
	local function state(name)
		local s = onTarget(name)
		if s then return s end
		for _, other in ipairs(set.covers and set.covers[name] or {}) do
			s = onTarget(other)
			if s then return s end
		end
	end
	local states = {}
	for _, name in ipairs(set.spells) do
		local s = state(name)
		if s == "unknown" then return nil end
		states[name] = s
		if s == "mine" and set.onePerCaster then return {} end
	end
	local list = {}
	for _, name in ipairs(set.order[targetClass] or set.order.default) do
		if known(name) and not states[name] then list[#list + 1] = name end
	end
	return list
end
