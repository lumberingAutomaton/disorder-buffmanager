-- Tests ns.Pick (Buffs.lua): which buttons one party member gets. Usage: lua dev/pick_check.lua (from the addon folder).
local ns = {}
assert(loadfile("Buffs.lua"))("Disorder_BuffManager", ns)
local P = ns.BUFFS.PALADIN
local M, W, K = "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings"

local function knows(...)
	local s = {}
	for _, n in ipairs({ ... }) do s[n] = true end
	return function(name) return s[name] end
end
local ALL = knows(M, W, K)
local function auras(t) return function(name) return t[name] end end
local NONE = auras({})

local fails = 0
local function check(label, got, want)
	local g = got and table.concat(got, ", ") or "nil"
	local w = want and table.concat(want, ", ") or "nil"
	if g ~= w then
		fails = fails + 1
		print("FAIL " .. label .. ": got {" .. g .. "}, want {" .. w .. "}")
	end
end

check("warrior, nothing on", ns.Pick(P, "WARRIOR", ALL, NONE), { M, K })
check("mage, nothing on", ns.Pick(P, "MAGE", ALL, NONE), { W, K })
check("hunter, nothing on", ns.Pick(P, "HUNTER", ALL, NONE), { M, K, W })
check("unlisted class uses default", ns.Pick(P, "DEATHKNIGHT", ALL, NONE), { K, W, M })
check("no Kings talent", ns.Pick(P, "WARRIOR", knows(M, W), NONE), { M })
check("my blessing on: no buttons", ns.Pick(P, "WARRIOR", ALL, auras({ [K] = "mine" })), {})
check("my blessing not in their list still counts", ns.Pick(P, "WARRIOR", ALL, auras({ [W] = "mine" })), {})
check("another paladin's Kings: skip Kings", ns.Pick(P, "WARRIOR", ALL, auras({ [K] = "other" })), { M })
check("greater blessing covers", ns.Pick(P, "MAGE", ALL, auras({ ["Greater Blessing of Wisdom"] = "other" })), { K })
check("my greater blessing: no buttons", ns.Pick(P, "MAGE", ALL, auras({ ["Greater Blessing of Kings"] = "mine" })), {})
check("secret aura: show nothing", ns.Pick(P, "MAGE", ALL, auras({ [M] = "unknown" })), nil)

if fails > 0 then print(fails .. " failed"); os.exit(1) end
print("pick OK")
