-- ShamanWheel.lua -- Ready2Quest 2.2.0 : la roue des totems (disposition B)
--
-- Tiens la touche : la roue s'ouvre sous le curseur ; vise ; relâche : le
-- totem part. Un secteur par élément (Terre, Feu, Eau, Air dans le sens des
-- aiguilles depuis le haut) ; geste court (couronne intérieure) = le totem
-- favori de l'élément, geste long (couronne extérieure) = le totem visé.
-- Spécification : docs/r2q-chamane/PLAN.md, section 4.
--
-- Un addon ne lance pas un sort : un bouton sécurisé pressé par le joueur le
-- peut. Toute la décision se prend donc dans un extrait sécurisé
-- (SecureHandlerWrapScript sur le clic du bouton), à partir d'attributs posés
-- hors combat ; il rend le nom de la part visée et le bouton lance le sort de
-- cette part (attributs type-<part>, spell-<part>). La géométrie est un seul
-- texte (ns.SHAMAN_WHEEL_GEOMETRY) : le même code tourne dans l'extrait
-- sécurisé et dans l'affichage (ShamanWheelView.lua), un test les compare.
--
-- 2.2.0 bêta 1 (R1, la preuve en jeu) : contenu par défaut (trois totems par
-- élément, dans l'ordre d'utilité, favori = le premier), touche dans le menu
-- Raccourcis du jeu (section Ready2Quest), aucun réglage encore.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end
local L = ns.L

local FR = {
	BIND_HEADER_R2Q      = "Ready2Quest",
	BIND_SHAMAN_WHEEL    = "Roue des totems",
	ELEMENT_EARTH        = "Terre",
	ELEMENT_FIRE         = "Feu",
	ELEMENT_WATER        = "Eau",
	ELEMENT_AIR          = "Air",
	SHAMAN_WHEEL_FAV     = "favori",
	SHAMAN_WHEEL_NONE    = "Pas encore de totem : le premier vient au niveau 4.",
	SHAMAN_WHEEL_NOITEM  = "Objet-totem manquant",
	SHAMAN_WHEEL_NOKEY   = "Roue des totems : choisis sa touche dans Raccourcis, section Ready2Quest.",
}
local EN = {
	BIND_HEADER_R2Q      = "Ready2Quest",
	BIND_SHAMAN_WHEEL    = "Totem wheel",
	ELEMENT_EARTH        = "Earth",
	ELEMENT_FIRE         = "Fire",
	ELEMENT_WATER        = "Water",
	ELEMENT_AIR          = "Air",
	SHAMAN_WHEEL_FAV     = "favourite",
	SHAMAN_WHEEL_NONE    = "No totem yet: the first one comes at level 4.",
	SHAMAN_WHEEL_NOITEM  = "Totem item missing",
	SHAMAN_WHEEL_NOKEY   = "Totem wheel: pick its key in Key Bindings, Ready2Quest section.",
}
ns.RegisterStrings(FR, EN)
ns.RegisterDefaults({ shamanWheel = true })

local BUTTON_NAME = "Ready2QuestTotemWheel"
ns.SHAMAN_WHEEL_BINDING = "CLICK " .. BUTTON_NAME .. ":LeftButton"
_G.BINDING_HEADER_READY2QUEST = L.BIND_HEADER_R2Q
_G["BINDING_NAME_" .. ns.SHAMAN_WHEEL_BINDING] = L.BIND_SHAMAN_WHEEL

local function Plain(value)
	if ns.Plain then return ns.Plain(value) end
	return value
end

-- ---------------------------------------------------------------------------
-- La géométrie : un seul texte, pour l'extrait sécurisé et pour l'affichage
-- ---------------------------------------------------------------------------
-- Entrées : dx, dy (du centre au curseur, en points d'interface, y vers le
-- haut) et `owner` (ses attributs : sectors, dead, inner, count<q>,
-- locked<q>). Sortie : `result`, le nom de la part (« fav<q> », « s<q>_<n> »)
-- ou false. Pas de fonction ni de table : l'environnement restreint du client
-- les refuse. Angle 0 = haut, sens des aiguilles d'une montre.
ns.SHAMAN_WHEEL_GEOMETRY = [[
local result = false
local sectors = owner:GetAttribute("sectors") or 0
local dist = math.sqrt(dx * dx + dy * dy)
if sectors > 0 and dist >= (owner:GetAttribute("dead") or 0) then
	local angle = (math.deg(math.atan2(dx, dy)) + 360) % 360
	local span = 360 / sectors
	local turned = (angle + span / 2) % 360
	local q = math.floor(turned / span) + 1
	if q > sectors then q = sectors end
	if not owner:GetAttribute("locked" .. q) then
		if dist < (owner:GetAttribute("inner") or 0) then
			result = "fav" .. q
		else
			local k = owner:GetAttribute("count" .. q) or 0
			if k > 0 then
				local sub
				if sectors == 1 then
					sub = math.floor(((angle + 180 / k) % 360) / (360 / k))
				else
					sub = math.floor((turned - (q - 1) * span) / (span / k))
				end
				if sub > k - 1 then sub = k - 1 end
				if sub < 0 then sub = 0 end
				result = "s" .. q .. "_" .. (sub + 1)
			end
		end
	end
end
]]

-- Le centre de la roue, ramené à l'intérieur de l'écran (fractions 0 à 1)
ns.SHAMAN_WHEEL_CENTER = [[
if not owner:GetAttribute("atcursor") then x, y = 0.5, 0.5 end
local w, h = owner:GetWidth(), owner:GetHeight()
local reach = owner:GetAttribute("reach") or 0
local mx, my = reach / w, reach / h
if mx > 0.5 then mx = 0.5 end
if my > 0.5 then my = 0.5 end
if x < mx then x = mx elseif x > 1 - mx then x = 1 - mx end
if y < my then y = my elseif y > 1 - my then y = 1 - my end
]]

-- L'extrait sécurisé : à l'appui, ouvre (rien ne part) ; au relâchement,
-- rend la part visée (ou false : rien ne part)
ns.SHAMAN_WHEEL_SNIPPET = [[
if down then
	local x, y = owner:GetMousePosition()
	if not x then return false end
	if (owner:GetAttribute("sectors") or 0) == 0 then
		self:CallMethod("WheelEmpty")
		return false
	end
]] .. ns.SHAMAN_WHEEL_CENTER .. [[
	self:SetAttribute("ox", x)
	self:SetAttribute("oy", y)
	self:CallMethod("WheelOpen", x, y)
	return false
end
self:CallMethod("WheelClose")
local ox, oy = self:GetAttribute("ox"), self:GetAttribute("oy")
self:SetAttribute("ox", nil)
self:SetAttribute("oy", nil)
local mx, my = owner:GetMousePosition()
if not (mx and ox) then return false end
local dx, dy = (mx - ox) * owner:GetWidth(), (my - oy) * owner:GetHeight()
]] .. ns.SHAMAN_WHEEL_GEOMETRY .. [[
return result
]]

-- La géométrie en Lua ordinaire, pour l'affichage et les tests :
-- pick(dx, dy, owner) -> part ou false ; center(x, y, owner) -> x, y
local load5 = rawget(_G, "loadstring") or load
ns.ShamanWheelPick = load5("local dx, dy, owner = ...\n" .. ns.SHAMAN_WHEEL_GEOMETRY .. "\nreturn result", "wheel-geometry")
ns.ShamanWheelCenter = load5("local x, y, owner = ...\n" .. ns.SHAMAN_WHEEL_CENTER .. "\nreturn x, y", "wheel-center")

-- ---------------------------------------------------------------------------
-- Le contenu : par élément, les totems de la roue (hors combat)
-- ---------------------------------------------------------------------------
-- Rend la liste des secteurs : { element, locked, totems = { { key, spell, name, icon } }, fav }
function ns:ShamanWheelContent()
	local sectors = {}
	local per = ns.SHAMAN_WHEEL.perElement
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local list = {}
		for _, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
			if #list < per then
				local rank = self:ShamanHighestRank(totem)
				if rank then
					list[#list + 1] = { key = totem.key, spell = rank, name = self:ShamanSpellName(rank),
						icon = self:ShamanSpellIcon(rank) }
				end
			end
		end
		if #list > 0 then
			-- objet-totem illisible : on ne verrouille pas (« je ne sais pas »)
			local locked = self:ShamanHasTotemItem(element) == false
			sectors[#sectors + 1] = { element = element, locked = locked, totems = list, fav = list[1] }
		end
	end
	return sectors
end

-- Les attributs du cadre plein écran (lus par la géométrie) et du bouton
-- (le sort de chaque part), à partir du contenu. `apply(frame, key, value)`.
function ns:ShamanWheelAttributes(sectors, scale)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	local owner = { sectors = #sectors, dead = w.dead * scale, inner = w.inner * scale,
		reach = (w.outer + w.margin) * scale, atcursor = true }
	local button = {}
	for q = 1, 4 do
		local sector = sectors[q]
		owner["count" .. q] = sector and #sector.totems or nil
		owner["locked" .. q] = sector and sector.locked or nil
		button["type-fav" .. q], button["spell-fav" .. q] = nil, nil
		for n = 1, 8 do button["type-s" .. q .. "_" .. n], button["spell-s" .. q .. "_" .. n] = nil, nil end
		if sector and not sector.locked then
			-- le nom du sort : le jeu lance le rang le plus haut appris
			local fav = sector.fav
			button["type-fav" .. q], button["spell-fav" .. q] = "spell", fav.name or fav.spell
			for n, totem in ipairs(sector.totems) do
				button["type-s" .. q .. "_" .. n], button["spell-s" .. q .. "_" .. n] = "spell", totem.name or totem.spell
			end
		end
	end
	return owner, button
end

-- ---------------------------------------------------------------------------
-- Les cadres sécurisés (créés au chargement, chamane seulement)
-- ---------------------------------------------------------------------------
local wheel = {}
ns.shamanWheel = wheel

local function InCombat()
	local fn = rawget(_G, "InCombatLockdown")
	if type(fn) ~= "function" then return false end
	local ok, value = pcall(fn)
	return ok and Plain(value) == true
end

local function BoundKey()
	local fn = rawget(_G, "GetBindingKey")
	if type(fn) ~= "function" then return nil end
	local ok, key = pcall(fn, ns.SHAMAN_WHEEL_BINDING)
	if not ok then return nil end
	return Plain(key)
end
ns.ShamanWheelKey = BoundKey

function ns:ShamanWheelBuild()
	if wheel.button then return wheel end
	if type(rawget(_G, "CreateFrame")) ~= "function" or type(rawget(_G, "SecureHandlerWrapScript")) ~= "function" then
		return nil
	end
	-- le cadre plein écran : lit la position du curseur, ne capte pas la souris
	local owner = CreateFrame("Frame", "Ready2QuestTotemWheelHeader", UIParent, "SecureHandlerBaseTemplate")
	owner:SetAllPoints(UIParent)
	if owner.EnableMouse then owner:EnableMouse(false) end
	-- le bouton invisible qui reçoit la touche (appui et relâchement)
	local button = CreateFrame("Button", BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
	button:SetSize(1, 1)
	button:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 10, -10)
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetAttribute("useOnKeyDown", false)
	button:SetAttribute("unit", "player")
	SecureHandlerWrapScript(button, "OnClick", owner, ns.SHAMAN_WHEEL_SNIPPET)
	-- l'affichage, hors code sécurisé
	button.WheelOpen = function(_, x, y) ns:ShamanWheelOpen(x, y) end
	button.WheelClose = function() ns:ShamanWheelClose() end
	button.WheelEmpty = function()
		if not wheel.saidEmpty then
			wheel.saidEmpty = true
			ns:Print(L.SHAMAN_WHEEL_NONE)
		end
	end
	-- la sonde : chaque clic reçu (appui, relâchement)
	button:HookScript("OnClick", function(_, which, down)
		wheel.clicks = (wheel.clicks or 0) + 1
		wheel.lastClick = tostring(which) .. (down and " down" or " up")
	end)
	wheel.owner, wheel.button = owner, button
	return wheel
end

-- Pose le contenu (hors combat ; en combat : à la fin du combat)
function ns:ShamanWheelRefresh()
	if not wheel.button then return false end
	if InCombat() then
		wheel.pending = true
		return false
	end
	wheel.pending = nil
	local on = self:DB().shamanWheel ~= false
	local sectors = on and self:ShamanWheelContent() or {}
	local ownerAttrs, buttonAttrs = self:ShamanWheelAttributes(sectors, wheel.scale)
	for key, value in pairs(ownerAttrs) do wheel.owner:SetAttribute(key, value) end
	for q = 1, 4 do
		if ownerAttrs["count" .. q] == nil then wheel.owner:SetAttribute("count" .. q, nil) end
		if ownerAttrs["locked" .. q] == nil then wheel.owner:SetAttribute("locked" .. q, nil) end
	end
	for q = 1, 4 do
		wheel.button:SetAttribute("type-fav" .. q, buttonAttrs["type-fav" .. q])
		wheel.button:SetAttribute("spell-fav" .. q, buttonAttrs["spell-fav" .. q])
		for n = 1, 8 do
			wheel.button:SetAttribute("type-s" .. q .. "_" .. n, buttonAttrs["type-s" .. q .. "_" .. n])
			wheel.button:SetAttribute("spell-s" .. q .. "_" .. n, buttonAttrs["spell-s" .. q .. "_" .. n])
		end
	end
	wheel.sectors, wheel.attrs = sectors, ownerAttrs
	return true
end

-- Ce que la sonde dit de la roue
function ns:ShamanWheelDiagLines(line)
	local key = BoundKey()
	local parts = {}
	for q, sector in ipairs(wheel.sectors or {}) do
		local names = {}
		for _, totem in ipairs(sector.totems) do names[#names + 1] = totem.key end
		parts[#parts + 1] = sector.element .. (sector.locked and "(locked)" or "") .. ":" .. table.concat(names, ",")
	end
	line(self, "wheel: key " .. tostring(key) .. " ; built " .. tostring(wheel.button ~= nil) .. " ; pending "
		.. tostring(wheel.pending == true) .. " ; clicks " .. tostring(wheel.clicks or 0) .. " (last " .. tostring(wheel.lastClick)
		.. ") ; last part " .. tostring(wheel.lastPart))
	line(self, "wheel sectors: " .. (#parts > 0 and table.concat(parts, " ") or "none"))
end

-- Les événements : contenu à jour hors combat
if ns.On and not ns.SHAMAN_TEST then
	local function Refresh() ns:ShamanWheelRefresh() end
	ns.On("PLAYER_ENTERING_WORLD", "shaman", function()
		ns:ShamanWheelBuild()
		Refresh()
		local key = BoundKey()
		if not key and not wheel.saidKey and (wheel.sectors and #wheel.sectors > 0) then
			wheel.saidKey = true
			ns:Print(L.SHAMAN_WHEEL_NOKEY)
		end
	end, "shaman:wheel")
	ns.On("SPELLS_CHANGED", "shaman", Refresh, "shaman:wheel")
	ns.On("BAG_UPDATE_DELAYED", "shaman", Refresh, "shaman:wheel")
	ns.On("PLAYER_REGEN_ENABLED", "shaman", function() if wheel.pending then Refresh() end end, "shaman:wheel")
end

if ns.Mark then ns.Mark("ShamanWheel") end
