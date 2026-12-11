-- BuffManager: a column of small buttons beside each party frame, centred on it, one per buff that member is
-- missing, best first at the top (Buffs.lua decides which and in what order). Click one to cast it on them.
-- Raid frames touch each other, so theirs is inside the frame, at its right edge.
-- Where the game hides buffs from addons (a PvP match, say), a second column to the left of the buttons shows which
-- of those buffs the member has, row for row. The game fills it in; the addon can't tell what it shows.
--
-- The buttons are secure (they cast spells), so the game won't let an addon move, hide or change them in combat.
-- So in combat the game itself hides them all (a state driver on their parent), and every update waits for
-- combat to end. Nothing is meant to be buffed in combat anyway: Forever's blessings last an hour.

local ADDON, ns = ...

local SIZE, GAP = 12, 1 -- button size, and the space between buttons and beside the party frame
local HAS_ALPHA = 0.6 -- the "has" icons are fainter than the buttons: they're only for looking at
local TICK = 0.5 -- seconds between checks for things no event reports: range, death, the party frame style
local RAID_DELAY = 0.2 -- seconds an event's update waits in a raid, where buffs change all the time

local _, playerClass = UnitClass("player")
local set = ns.BUFFS[playerClass]
if not set then return end -- this class hands out nothing (yet)

local root = CreateFrame("Frame", "DisorderBuffManager", UIParent, "SecureHandlerStateTemplate")
local driverOn = false
local function EnsureDriver()
	if driverOn or InCombatLockdown() then return end
	RegisterStateDriver(root, "visibility", "[combat] hide; show")
	driverOn = true
end

-- The player's spells by name, to the spell ID of the last rank in the spellbook (for the tooltip and icon).
-- Casting uses the name, which casts the highest rank.
local known = {}
local function ScanSpellbook()
	wipe(known)
	for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
		if line then
			for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
				local info = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)
				if info and info.spellID and info.itemType == Enum.SpellBookItemType.Spell then
					known[info.name] = info.spellID
				end
			end
		end
	end
end
local function Known(name) return known[name] ~= nil end

-- Who the player has buffed with these buttons: GUID to when. Only used where the game hides buffs from addons (a
-- PvP match, say): there a hidden buff reads as no buff at all. Forgotten on death, after an hour, and on zoning.
local LASTS = 3600
local blessed = {}
local clicked -- the last button press, until its cast succeeds: { guid, name, time }
local function GUID(unit)
	local guid = UnitGUID(unit)
	if not issecretvalue(guid) then return guid end
end
local function Blessed(unit)
	local guid = GUID(unit)
	local at = guid and blessed[guid]
	return at and GetTime() - at < LASTS
end
local function OnCast(spellID) -- true if it was a button's cast
	if not clicked or issecretvalue(spellID) then return end
	if C_Spell.GetSpellName(spellID) ~= clicked.name then return end
	if GetTime() - clicked.time < 2 then blessed[clicked.guid] = GetTime() end
	clicked = nil
	return true
end

-- Whose this buff is on the unit, as ns.Pick wants it. Aura data can be secret on Forever: testing a secret
-- value throws an error even inside pcall, so issecretvalue comes first and a secret answer is "unknown".
local function OnTarget(unit)
	return function(name)
		if known[name] and C_Secrets.ShouldSpellAuraBeSecret(known[name]) then
			return Blessed(unit) and "mine" or nil
		end
		local aura = C_UnitAuras.GetAuraDataBySpellName(unit, name, "HELPFUL")
		if issecretvalue(aura) then return "unknown" end
		if not aura then return nil end
		local mine = aura.isFromPlayerOrPlayerPet
		if issecretvalue(mine) then return "unknown" end
		return mine and "mine" or "other"
	end
end

-- The party frames on screen, whichever Edit Mode style is in use, or in a raid the raid frames, by group or as
-- one list. Raid-style and raid frames include the player's own. Second result: whether they're raid frames.
local function MemberFrames()
	local list = {}
	local function add(f)
		if f and f:IsVisible() and f.unit and UnitExists(f.unit) then list[#list + 1] = f end
	end
	if IsInRaid() then
		local function addMember(f) -- the list also holds pets and the main tanks' targets
			if f.unit and (f.unit == "player" or f.unit:match("^raid%d+$")) then add(f) end
		end
		for g = 1, MAX_RAID_GROUPS do
			local group = _G["CompactRaidGroup" .. g]
			for _, f in ipairs(group and group.memberUnitFrames or {}) do addMember(f) end
		end
		local i = 1
		while _G["CompactRaidFrame" .. i] do
			addMember(_G["CompactRaidFrame" .. i])
			i = i + 1
		end
		return list, true
	end
	if EditModeManagerFrame and EditModeManagerFrame:UseRaidStylePartyFrames() then
		if CompactPartyFrame then
			for _, f in ipairs(CompactPartyFrame.memberUnitFrames or {}) do add(f) end
		end
	elseif PartyFrame then
		for i = 1, MAX_PARTY_MEMBERS do add(PartyFrame:GetPartyMemberFrame(i)) end
	end
	return list, false
end

-- Whether the unit is in range of the player's buffs (they share one range), checked with the first one known.
-- A member out of range gets no column (user, 2026-12-05). An unclear or secret answer counts as out of range.
local function InRange(unit)
	for _, name in ipairs(set.spells) do
		if known[name] then
			local r = C_Spell.IsSpellInRange(known[name], unit)
			return not issecretvalue(r) and r == true
		end
	end
	return false
end

local buttons = {}
local function Button(i)
	if buttons[i] then return buttons[i] end
	local b = CreateFrame("Button", "DisorderBuffManagerButton" .. i, root, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false) -- else an Up-only button does nothing (ActionButtonUseKeyDown is on)
	b:SetAttribute("type", "spell")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetSpellByID(self.spellID)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("PreClick", function(self)
		local guid = GUID(self.unit)
		clicked = guid and { guid = guid, name = self.name, time = GetTime() }
	end)
	buttons[i] = b
	return b
end

-- The "has" columns, by the rows they show ("Blessing of Might,Blessing of Kings"), since a column's icons can't be
-- moved later: the game locks them to addons while buffs are hidden, so each is set up fully as it's made.
local columns = {}
local function MakeColumn(rows)
	local holder = CreateFrame("Frame", nil, root)
	holder:SetSize(SIZE, #rows * SIZE + (#rows - 1) * GAP)
	local container = CreateFrame("AuraContainer", nil, holder, "CustomAuraContainerTemplate")
	container:SetAllPoints(holder)
	for i, name in ipairs(rows) do
		local ids = {}
		for _, id in ipairs(set.ids[name]) do ids[id] = true end
		ids[known[name]] = true
		container:AddAuraSlot(name, "HELPFUL", {
			candidateFilters = { includeSpellIDs = ids },
			initializeFrame = function(b)
				b:SetSize(SIZE, SIZE)
				b:SetPoint("TOP", holder, "TOP", 0, -(i - 1) * (SIZE + GAP))
				b:SetAlpha(HAS_ALPHA)
				local icon = b:CreateTexture(nil, "ARTWORK")
				icon:SetAllPoints()
				icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				b:SetIcon(icon)
			end,
		})
	end
	holder.container = container
	return holder
end

local columnsFailed = false -- reported once; the buttons go on working without the columns
local function Column(rows, used)
	if columnsFailed or #rows == 0 then return end
	local key = table.concat(rows, ",")
	local pool = columns[key] or {}
	columns[key] = pool
	used[key] = (used[key] or 0) + 1
	local i = used[key]
	if not pool[i] then
		local ok, made = xpcall(function() return MakeColumn(rows) end, geterrorhandler())
		if not ok then columnsFailed = true return end
		pool[i] = made
	end
	return pool[i]
end

-- The rows for a target class where buffs are hidden: every buff it wants that the player knows.
local function Rows(class)
	local rows = {}
	for _, name in ipairs(set.order[class] or set.order.default) do
		if known[name] then rows[#rows + 1] = name end
	end
	return rows
end

local function Hidden()
	for _, name in ipairs(set.spells) do
		if known[name] and C_Secrets.ShouldSpellAuraBeSecret(known[name]) then return true end
	end
	return false
end

local rosterChanged = false -- a unit may be someone else now, which the columns don't notice by themselves
local function Update()
	local frames, raid = MemberFrames()
	for _, frame in ipairs(frames) do -- in combat too, or a death and release during it would be missed
		local guid = UnitIsDeadOrGhost(frame.unit) and GUID(frame.unit)
		if guid then blessed[guid] = nil end
	end
	if InCombatLockdown() then return end
	EnsureDriver()
	local n = 0
	local hidden, used = Hidden(), {}
	for _, frame in ipairs(frames) do
		local unit = frame.unit
		local list, column
		if UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitCanAssist("player", unit)
				and InRange(unit) then
			local _, class = UnitClass(unit)
			list = ns.Pick(set, class, Known, OnTarget(unit))
			column = hidden and list and #list > 0 and Column(Rows(class), used) -- no buttons, no column
		end
		list = list or {}
		local top = (#list * SIZE + (#list - 1) * GAP) / 2 -- a column centred on the frame's right edge
		if column then
			column:ClearAllPoints()
			if raid then
				column:SetPoint("RIGHT", frame, "RIGHT", -2 - SIZE - GAP, 0)
			else
				column:SetPoint("LEFT", frame, "RIGHT", GAP, 0)
			end
			column:SetFrameStrata(frame:GetFrameStrata())
			column:SetFrameLevel(frame:GetFrameLevel() + 20)
			column.container:SetUnit(unit)
			if rosterChanged then column.container:UpdateAllAuras() end
			column:Show()
		end
		local prev
		for _, name in ipairs(list) do
			n = n + 1
			local b = Button(n)
			b:ClearAllPoints()
			b:SetFrameStrata(frame:GetFrameStrata())
			b:SetFrameLevel(frame:GetFrameLevel() + 20) -- above the frame, so the button gets the click
			if prev then
				b:SetPoint("TOP", prev, "BOTTOM", 0, -GAP)
			elseif raid then
				b:SetPoint("TOPRIGHT", frame, "RIGHT", -2, top)
			else
				b:SetPoint("TOPLEFT", frame, "RIGHT", column and GAP + SIZE + GAP or GAP, top)
			end
			b:SetAttribute("unit", unit)
			b:SetAttribute("spell", name)
			b.unit, b.name, b.spellID = unit, name, known[name]
			b.icon:SetTexture(C_Spell.GetSpellTexture(b.spellID))
			b:Show()
			prev = b
		end
	end
	for i = n + 1, #buttons do buttons[i]:Hide() end
	for key, pool in pairs(columns) do
		for i = (used[key] or 0) + 1, #pool do pool[i]:Hide() end
	end
	rosterChanged = false
end

-- Events ask for an update on the next frame, so a burst of them costs one.
local pending = false
local function Request()
	if pending then return end
	pending = true
	C_Timer.After(IsInRaid() and RAID_DELAY or 0, function() pending = false; Update() end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("UNIT_AURA")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:SetScript("OnEvent", function(_, event, unit, _, spellID)
	if event == "UNIT_SPELLCAST_SUCCEEDED" then
		if OnCast(spellID) then Update() end -- at once, or the "has" icon fills in before both columns go
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then wipe(blessed) end
	if event == "GROUP_ROSTER_UPDATE" then rosterChanged = true end
	if event == "UNIT_AURA" and not (unit == "player" or (unit and (unit:match("^party%d$") or unit:match("^raid%d+$")))) then return end
	if event == "PLAYER_LOGIN" or event == "SPELLS_CHANGED" then ScanSpellbook() end
	if event == "PLAYER_LOGIN" then C_Timer.NewTicker(TICK, Update) end
	Request()
end)
