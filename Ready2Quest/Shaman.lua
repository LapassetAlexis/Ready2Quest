-- Shaman.lua -- Ready2Quest 2.2.0 : l'aide au chamane, le socle commun
--
-- Garde de classe (rien pour les autres classes : pas de table, pas
-- d'horloge), totems connus et leur rang le plus haut, objets-totems dans
-- les sacs, et la sonde « /r2q diag chamane » (PLAN.md, lot 0) : ce que le
-- client laisse lire hors combat et en combat, en lignes courtes faites pour
-- une capture d'écran.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end

local L = ns.L
local Theme = ns.Theme
-- rapport technique : mêmes mots dans toutes les langues, comme /r2q diag
local DIAG = {
	SHAMAN_DIAG_HEADER = Theme.T_GREEN .. "Ready2Quest shaman probe|r (%s, combat %s, level %s)",
	SHAMAN_DIAG_LINE   = "  " .. Theme.T_GREEN .. "[shaman]|r ",
}

local function Plain(value)
	if ns.Plain then return ns.Plain(value) end
	return value
end

-- appel protégé : nil si la fonction manque ou échoue
local function Ask(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d, e, f, g = pcall(fn, ...)
	if not ok then return nil end
	return a, b, c, d, e, f, g
end

local function Known(spellID)
	local known = rawget(_G, "IsPlayerSpell") or rawget(_G, "IsSpellKnown")
	return Plain(Ask(known, spellID)) == true
end

function ns:ShamanKnows(spellID) return Known(spellID) end

-- Le rang le plus haut appris d'un totem (identifiant), ou nil
function ns:ShamanHighestRank(totem)
	local best
	for _, id in ipairs(totem.ranks) do
		if Known(id) then best = id end
	end
	return best
end

-- L'objet-totem de l'élément est-il dans les sacs ? true, false, ou nil (illisible)
function ns:ShamanHasTotemItem(element)
	local info = ns.SHAMAN_TOTEM_ITEMS[element]
	if not info then return nil end
	local api = rawget(_G, "C_Item")
	local count = Ask(api and api.GetItemCount, info.item)
	if count == nil then count = Ask(rawget(_G, "GetItemCount"), info.item) end
	count = Plain(count)
	if type(count) ~= "number" then return nil end
	return count > 0
end

-- Le nom d'un sort, donné par le jeu (langue du client)
function ns:ShamanSpellName(spellID)
	local api = rawget(_G, "C_Spell")
	local name = Plain(Ask(api and api.GetSpellName, spellID))
	if type(name) ~= "string" then name = Plain(Ask(rawget(_G, "GetSpellInfo"), spellID)) end
	return type(name) == "string" and name or nil
end

function ns:ShamanSpellIcon(spellID)
	local api = rawget(_G, "C_Spell")
	local icon = Plain(Ask(api and api.GetSpellTexture, spellID))
	if icon == nil then icon = Plain(Ask(rawget(_G, "GetSpellTexture"), spellID)) end
	return icon
end

-- ---------------------------------------------------------------------------
-- La sonde : /r2q diag chamane
-- ---------------------------------------------------------------------------
-- Une valeur décrite sans jamais la comparer : « secret », son type, ou sa
-- valeur quand elle est lisible
local function Describe(value)
	local isSecret = rawget(_G, "issecretvalue")
	if type(isSecret) == "function" then
		local ok, secret = pcall(isSecret, value)
		if ok and secret then return "secret" end
	end
	if value == nil then return "nil" end
	local kind = type(value)
	if kind == "number" then return string.format("%.1f", value) end
	if kind == "string" then return '"' .. value:sub(1, 24) .. '"' end
	if kind == "boolean" then return tostring(value) end
	return kind
end

local function Line(self, text) self:Print(DIAG.SHAMAN_DIAG_LINE .. text) end

local function DescribeAll(...)
	local parts = {}
	for i = 1, select("#", ...) do parts[#parts + 1] = Describe((select(i, ...))) end
	return table.concat(parts, ", ")
end

function ns:ShamanDiag(moment)
	local inCombat = Plain(Ask(rawget(_G, "InCombatLockdown"))) == true
	self:Print(string.format(DIAG.SHAMAN_DIAG_HEADER, tostring(moment or "now"), tostring(inCombat),
		Describe(Ask(rawget(_G, "UnitLevel"), "player"))))
	local secrets = rawget(_G, "C_Secrets")
	if secrets then
		Line(self, "C_Secrets.HasSecretRestrictions: " .. Describe(Ask(secrets.HasSecretRestrictions)))
	else
		Line(self, "C_Secrets: absent")
	end
	-- les totems posés, emplacement par emplacement
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local slot = ns.SHAMAN_TOTEM_SLOTS[element]
		local slotSecret = secrets and Describe(Ask(secrets.ShouldTotemSlotBeSecret, slot)) or "-"
		Line(self, string.format("slot %d (%s): GetTotemInfo = %s ; timeLeft %s ; slotSecret %s", slot, element,
			DescribeAll(Ask(rawget(_G, "GetTotemInfo"), slot)), Describe(Ask(rawget(_G, "GetTotemTimeLeft"), slot)), slotSecret))
	end
	-- objets-totems et totems connus
	local items, known = {}, {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		items[#items + 1] = element .. "=" .. tostring(self:ShamanHasTotemItem(element))
		for _, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
			local rank = self:ShamanHighestRank(totem)
			if rank then
				local secretSpell = secrets and Describe(Ask(secrets.ShouldTotemSpellBeSecret, rank)) or "-"
				known[#known + 1] = totem.key .. "@" .. rank .. "(" .. secretSpell .. ")"
			end
		end
	end
	Line(self, "totem items: " .. table.concat(items, " "))
	Line(self, "known totems: " .. (#known > 0 and table.concat(known, " ") or "none"))
	-- l'arme enchantée
	local paper = rawget(_G, "C_PaperDollInfo")
	if paper and paper.GetTemporaryEnchantmentInfo then
		Line(self, "temp enchant (C_PaperDollInfo): " .. DescribeAll(Ask(paper.GetTemporaryEnchantmentInfo)))
	end
	Line(self, "GetWeaponEnchantInfo: " .. DescribeAll(Ask(rawget(_G, "GetWeaponEnchantInfo"))))
	-- le bouclier de foudre (rang 1 : 324)
	local auras = rawget(_G, "C_UnitAuras")
	if auras and auras.GetPlayerAuraBySpellID then
		local aura = Ask(auras.GetPlayerAuraBySpellID, 324)
		Line(self, "Lightning Shield aura (324): " .. Describe(aura))
	end
	-- recharges : Horion de terre (8042) et Réincarnation (20608)
	local spell = rawget(_G, "C_Spell")
	for _, id in ipairs({ 8042, 20608 }) do
		local cd = spell and Ask(spell.GetSpellCooldown, id)
		if type(cd) == "table" then
			Line(self, string.format("cooldown %d: start %s duration %s active %s", id, Describe(cd.startTime),
				Describe(cd.duration), Describe(cd.isActive)))
		else
			Line(self, "cooldown " .. id .. ": " .. Describe(cd))
		end
	end
	-- le mana
	Line(self, "mana: " .. Describe(Ask(rawget(_G, "UnitPower"), "player", 0)) .. " / "
		.. Describe(Ask(rawget(_G, "UnitPowerMax"), "player", 0)))
	-- la barre de totems du jeu et le cadre des totems
	local multi = rawget(_G, "MultiCastActionBarFrame")
	Line(self, "MultiCastActionBarFrame: " .. (multi and ("shown " .. Describe(Ask(multi.IsShown, multi))
		.. ", slots " .. Describe(multi.numActiveSlots)) or "absent")
		.. " ; TotemFrame: " .. (rawget(_G, "TotemFrame") and Describe(Ask(TotemFrame.IsShown, TotemFrame)) or "absent"))
	-- la roue
	if self.ShamanWheelDiagLines then self:ShamanWheelDiagLines(Line) end
	-- le journal du dernier combat
	local log = self.shamanProbeLog
	if log and #log > 0 then
		Line(self, "combat events: " .. table.concat(log, " | "))
	end
end

-- La sonde armée : elle se relance 2 s après le début du combat suivant et à
-- sa fin, et note les événements du combat entre les deux
function ns:ShamanProbeArm()
	self.shamanProbeArmed = true
	self.shamanProbeLog = {}
	if self.shamanProbeHooked or not ns.On then return end
	self.shamanProbeHooked = true
	ns.On("PLAYER_REGEN_DISABLED", "shaman", function()
		if not ns.shamanProbeArmed then return end
		ns.shamanProbeLog = {}
		local after = rawget(_G, "C_Timer")
		if after and after.After then after.After(2, function() ns:ShamanDiag("combat +2s") end) end
	end, "shaman:probe")
	ns.On("PLAYER_REGEN_ENABLED", "shaman", function()
		if not ns.shamanProbeArmed then return end
		ns.shamanProbeArmed = false
		ns:ShamanDiag("combat end")
	end, "shaman:probe")
	ns.On("PLAYER_TOTEM_UPDATE", "shaman", function(slot)
		local log = ns.shamanProbeLog
		if ns.shamanProbeArmed and log and #log < 30 then log[#log + 1] = "totem " .. Describe(slot) end
	end, "shaman:probe")
	ns.On("UNIT_SPELLCAST_SUCCEEDED", "shaman", function(unit, _, spellID)
		local log = ns.shamanProbeLog
		if ns.shamanProbeArmed and log and #log < 30 and Plain(unit) == "player" then
			log[#log + 1] = "cast " .. Describe(spellID)
		end
	end, "shaman:probe")
end

if ns.Mark then ns.Mark("Shaman") end
