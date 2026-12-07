-- Ready2Quest 2.2.0 : la roue des totems du chamane (ShamanData.lua,
-- Shaman.lua, ShamanWheel.lua, ShamanWheelView.lua). Le harnais n'est pas
-- chamane : les fichiers sortent dès la première ligne. Ici ils sont chargés
-- avec ns.SHAMAN_TEST, et l'interface du jeu est simulée localement (sorts
-- connus, objets-totems, cadres sécurisés), puis remise en fin de module.
local Check, Say, NS = T.Check, T.Say, T.NS
local ROOT = rawget(_G, "ADDON_ROOT") or "."
local load5 = rawget(_G, "loadstring") or load

local function ReadFile(path)
	local h = io.open(ROOT .. "/" .. path, "rb")
	if not h then return nil end
	local data = h:read("*a")
	h:close()
	return data
end

local SAVED = {}
for _, k in ipairs({ "IsPlayerSpell", "C_Item", "GetItemCount", "C_Spell", "InCombatLockdown", "issecretvalue",
	"GetTotemInfo", "GetTotemTimeLeft", "C_Secrets", "GetBindingKey", "SecureHandlerWrapScript", "Ready2QuestCharDB",
	"GetTime", "UnitLevel", "SetBinding", "GetBindingAction", "SaveBindings", "IsShiftKeyDown", "IsAltKeyDown", "IsControlKeyDown",
	"C_ActionBar" }) do
	SAVED[k] = rawget(_G, k)
end

local known, items, inCombat = {}, {}, false
_G.IsPlayerSpell = function(id) return known[id] == true end
_G.C_Item = { GetItemCount = function(id) return items[id] end }
_G.C_Spell = {
	GetSpellName = function(id) return "Totem " .. id end,
	GetSpellTexture = function(id) return 1000 + id end,
}
_G.InCombatLockdown = function() return inCombat end

NS.SHAMAN_TEST = true
for _, file in ipairs({ "ShamanData.lua", "Shaman.lua", "ShamanWheel.lua", "ShamanWheelView.lua", "ShamanOptions.lua" }) do
	local chunk, err = load5(ReadFile("Ready2Quest/" .. file), file)
	assert(chunk, err)
	chunk("Ready2Quest", NS)
end

-- ---------------------------------------------------------------------------
-- 1. La géométrie : l'extrait sécurisé et l'affichage rendent la même part
-- ---------------------------------------------------------------------------
-- Un faux cadre plein écran (1000 × 800) et un faux bouton ; l'extrait tourne
-- en Lua ordinaire avec self, button, down, owner
local W, H = 1000, 800
local function Owner(attrs)
	local o = { attrs = attrs, mx = 0.5, my = 0.5 }
	-- bêta 6 : le cadre plein écran du clic droit (montré pendant l'ouverture)
	o.catcher = { shown = false }
	function o.catcher:Show() self.shown = true end
	function o.catcher:Hide() self.shown = false end
	function o:GetAttribute(k) return self.attrs[k] end
	function o:GetWidth() return W end
	function o:GetHeight() return H end
	function o:GetMousePosition() return self.mx, self.my end
	function o:GetFrameRef(name) return name == "cancel" and self.catcher or nil end
	return o
end
local function Button()
	local b = { attrs = {}, calls = {}, bindings = {} }
	function b:SetAttribute(k, v) self.attrs[k] = v end
	function b:GetAttribute(k) return self.attrs[k] end
	function b:CallMethod(name, ...) self.calls[#self.calls + 1] = name end
	function b:SetBindingClick(_, key, _, which) self.bindings[key] = which end
	function b:ClearBindings() self.bindings = {} end
	return b
end
local snippet = assert(load5("local self, button, down, owner = ...\n" .. NS.SHAMAN_WHEEL_SNIPPET, "snippet"))

-- un geste : appui au point (px, py) (fractions), relâchement à (dx, dy) points du centre
local function Gesture(attrs, px, py, dx, dy)
	local owner, button = Owner(attrs), Button()
	owner.mx, owner.my = px, py
	local opened = snippet(button, "LeftButton", true, owner)
	local ox, oy = button.attrs.ox, button.attrs.oy
	if not ox then return opened, nil, button end
	owner.mx, owner.my = ox + dx / W, oy + dy / H
	return opened, snippet(button, "LeftButton", false, owner), button, ox, oy
end

local function Attrs(sectors, counts, extra)
	local a = { sectors = sectors, dead = 30, inner = 86, reach = 164, atcursor = true }
	for q = 1, sectors do a["count" .. q] = counts[q] end
	for k, v in pairs(extra or {}) do a[k] = v end
	return a
end

do
	Say("-- chamane : la roue, géométrie")
	local mismatch, checked = {}, 0
	for sectors = 1, 4 do
		local attrs = Attrs(sectors, { 3, 2, 3, 1 })
		local reader = NS.ShamanWheelAttrReader(attrs)
		for step = 0, 359 do
			-- un peu à côté des degrés ronds : pas pile sur une frontière (l'arrondi
			-- du passage en fractions d'écran y départagerait au hasard)
			local angle = step + 0.37
			for _, dist in ipairs({ 10, 58, 119, 200 }) do
				local dx, dy = dist * math.sin(math.rad(angle)), dist * math.cos(math.rad(angle))
				local opened, secure = Gesture(attrs, 0.5, 0.5, dx, dy)
				local shown = NS.ShamanWheelPick(dx, dy, reader)
				checked = checked + 1
				if opened ~= false or secure ~= shown then
					mismatch[#mismatch + 1] = sectors .. "/" .. angle .. "/" .. dist .. ":" .. tostring(secure) .. "~" .. tostring(shown)
				end
			end
		end
	end
	Check("[ROUE] l'extrait sécurisé rend la même part que l'affichage (1 à 4 éléments, 360 angles, 4 distances) ; à l'appui rien ne part",
		#mismatch == 0 and checked == 4 * 360 * 4, checked .. " ; " .. table.concat(mismatch, " ", 1, math.min(#mismatch, 5)))

	local four = NS.ShamanWheelAttrReader(Attrs(4, { 3, 3, 3, 3 }))
	local P = function(angle, dist, reader)
		return NS.ShamanWheelPick(dist * math.sin(math.rad(angle)), dist * math.cos(math.rad(angle)), reader)
	end
	Check("[ROUE] quatre éléments : centre rien, haut = Terre (favori court, parts longues), droite = Feu, bas = Eau, gauche = Air",
		P(0, 20, four) == false and P(0, 58, four) == "fav1" and P(90, 58, four) == "fav2" and P(180, 58, four) == "fav3"
		and P(270, 58, four) == "fav4" and P(-30 % 360, 119, four) == "s1_1" and P(0, 119, four) == "s1_2"
		and P(30, 119, four) == "s1_3" and P(90, 119, four) == "s2_2" and P(0, 400, four) == "s1_2")
	local one = NS.ShamanWheelAttrReader(Attrs(1, { 3 }))
	Check("[ROUE] un seul élément : tout le tour, la première part centrée en haut",
		P(0, 58, one) == "fav1" and P(200, 58, one) == "fav1" and P(0, 119, one) == "s1_1" and P(120, 119, one) == "s1_2"
		and P(240, 119, one) == "s1_3" and P(355, 119, one) == "s1_1")
	local locked = NS.ShamanWheelAttrReader(Attrs(2, { 2, 1 }, { locked2 = true }))
	Check("[ROUE] objet-totem absent : son secteur ne lance rien", P(180, 58, locked) == false and P(180, 119, locked) == false
		and P(0, 58, locked) == "fav1")

	-- bord de l'écran : le centre est ramené à l'intérieur, le même pour l'extrait et pour l'affichage
	local attrs = Attrs(4, { 3, 3, 3, 3 })
	local _, part, button, ox, oy = Gesture(attrs, 0.01, 0.99, 0, 58)
	local cx, cy = NS.ShamanWheelCenter(0.01, 0.99, Owner(attrs))
	Check("[ROUE] bord de l'écran : centre ramené dans l'écran (même calcul pour l'extrait et l'affichage), WheelOpen puis WheelClose",
		math.abs(ox - 164 / W) < 1e-9 and math.abs(oy - (1 - 164 / H)) < 1e-9 and cx == ox and cy == oy and part == "fav1"
		and button.calls[1] == "WheelOpen" and button.calls[2] == "WheelClose" and button.attrs.ox == nil,
		tostring(ox) .. "," .. tostring(oy))
	local empty = Attrs(0, {})
	local opened, _, b2 = Gesture(empty, 0.5, 0.5, 0, 0)
	Check("[ROUE] aucun totem : la touche ne fait rien et le dit (WheelEmpty)", opened == false and b2.calls[1] == "WheelEmpty")
	local centered = Attrs(4, { 3, 3, 3, 3 }, { atcursor = false })
	local _, _, _, cx2, cy2 = Gesture(centered, 0.2, 0.3, 0, 58)
	Check("[ROUE] réglé au centre de l'écran : la roue s'ouvre au milieu", cx2 == 0.5 and cy2 == 0.5)

	-- bêta 6 : annuler sans viser
	local attrs6 = Attrs(4, { 3, 3, 3, 3 }, { still = 8, far = 200 })
	-- Échap : la surcharge posée à l'appui clique le bouton sous le nom « cancel »
	local owner, button = Owner(attrs6), Button()
	snippet(button, "LeftButton", true, owner)
	local bound = button.bindings.ESCAPE == "cancel" and owner.catcher.shown
	snippet(button, "cancel", true, owner)
	local escHidden = not owner.catcher.shown and button.attrs.cancelled == true
	snippet(button, "cancel", false, owner)
	owner.mx, owner.my = 0.5, 0.5 + 119 / H
	local afterEsc = snippet(button, "LeftButton", false, owner)
	Check("[ROUE] Échap : posé à l'appui, annule (le cadre du clic droit se cache), rien ne part au relâchement, liaisons vidées",
		bound and escHidden and afterEsc == false and next(button.bindings) == nil and button.attrs.cancelled == nil
		and button.calls[2] == "WheelCancelled")
	-- clic droit : le cadre plein écran pose « cancelled » sur le bouton
	owner, button = Owner(attrs6), Button()
	snippet(button, "LeftButton", true, owner)
	button.attrs.cancelled = true
	owner.mx, owner.my = 0.5, 0.5 + 119 / H
	local afterRight = snippet(button, "LeftButton", false, owner)
	Check("[ROUE] clic droit : annulé, rien ne part ; le cadre se cache au relâchement", afterRight == false
		and not owner.catcher.shown)
	-- pas bougé : roue ramenée dans l'écran (coin), relâcher sans bouger ne lance rien
	owner, button = Owner(attrs6), Button()
	owner.mx, owner.my = 0.01, 0.99
	snippet(button, "LeftButton", true, owner)
	local still = snippet(button, "LeftButton", false, owner)
	owner.mx, owner.my = 0.01 + 3 / W, 0.99
	snippet(button, "LeftButton", true, owner)
	owner.mx = 0.01 + 40 / W
	local moved = snippet(button, "LeftButton", false, owner)
	-- au centre, avec le Rappel : relâcher sans bouger le lance
	local recallAttrs = Attrs(4, { 3, 3, 3, 3 }, { still = 8, center = "recall" })
	local _, recall = Gesture(recallAttrs, 0.5, 0.5, 0, 0)
	Check("[ROUE] pas bougé de 8 points : rien ne part (roue ramenée dans un coin) ; bougé : la part visée ; au centre, le Rappel part",
		still == false and moved ~= false and recall == "recall", tostring(still) .. " " .. tostring(moved))
	-- trop loin : au-delà de « far », rien ; en deçà, la part
	local _, farOut = Gesture(attrs6, 0.5, 0.5, 0, 250)
	local _, farIn = Gesture(attrs6, 0.5, 0.5, 0, 150)
	local _, noFar = Gesture(Attrs(4, { 3, 3, 3, 3 }), 0.5, 0.5, 0, 400)
	Check("[ROUE] trop loin de la roue (réglage) : rien ne part ; en deçà, la part ; sans réglage, seule la direction compte",
		farOut == false and farIn == "s1_2" and noFar == "s1_2", tostring(farOut) .. " " .. tostring(farIn))
	-- l'affichage montre « Annuler » dans ces zones
	local reader = attrs6
	local p1, z1 = NS:ShamanWheelPartAt(0, 250, reader, 0, 250)
	local p2, z2 = NS:ShamanWheelPartAt(0, 119, reader, 2, 2)
	local p3 = NS:ShamanWheelPartAt(0, 119, reader, 0, 119)
	Check("[ROUE] affichage : trop loin ou pas bougé = « Annuler » (zone d'annulation) ; sinon la part",
		p1 == "center" and z1 == true and p2 == "center" and z2 == true and p3 == "s1_2")
end

-- ---------------------------------------------------------------------------
-- 2. Le contenu par défaut et les attributs
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : la roue, contenu")
	-- niveau ~30 : Terre 5 connus (rangs variés), Feu 1, Eau rien, Air 1 (objet absent)
	known = { [8071] = true, [8154] = true, [8075] = true, [2484] = true, [8143] = true, [5730] = true,
		[3599] = true, [8512] = true }
	items = { [5175] = 1, [5176] = 1, [5177] = 0, [5178] = 0 }
	_G.Ready2QuestCharDB = nil
	local said = NS:ShamanWheelSettle(true)
	local sectors = NS:ShamanWheelContent()
	local earth, fire, air = sectors[1], sectors[2], sectors[3]
	Check("[ROUE] contenu : éléments connus seulement, tous les totems appris dans l'ordre d'utilité, favori = le premier, rang le plus haut",
		#sectors == 3 and earth.element == "earth" and #earth.totems == 5 and earth.totems[1].key == "strength"
		and earth.totems[2].key == "stoneskin" and earth.totems[2].spell == 8154 and earth.totems[3].key == "earthbind"
		and earth.totems[5].key == "stoneclaw"
		and earth.fav == earth.totems[1] and fire.element == "fire" and #fire.totems == 1 and air.element == "air"
		and air.locked == true and earth.locked == false and earth.totems[1].icon == 1000 + 8075,
		#sectors)
	items[5178] = nil
	local savedCount = rawget(_G, "GetItemCount")
	_G.GetItemCount = nil
	local unread = NS:ShamanWheelContent()
	_G.GetItemCount = savedCount
	Check("[ROUE] objet-totem illisible : pas verrouillé (« je ne sais pas »)", unread[3].locked == false)
	items[5178] = 0
	local owner, button = NS:ShamanWheelAttributes(sectors, 1)
	Check("[ROUE] attributs : secteurs, rayons, comptes ; le sort par son nom (le jeu prend le rang le plus haut) ; secteur verrouillé sans sort",
		owner.sectors == 3 and owner.dead == 30 and owner.inner == 86 and owner.count1 == 5 and owner.count2 == 1
		and owner.locked3 == true and button["type-fav1"] == "spell" and button["spell-fav1"] == "Totem 8075"
		and button["spell-s1_2"] == "Totem 8154" and button["spell-fav3"] == nil and button["type-s3_1"] == nil)
	local big = NS:ShamanWheelAttributes(sectors, 1.5)
	Check("[ROUE] taille : rayons à l'échelle", big.dead == 45 and big.inner == 129)
	local places = NS:ShamanWheelLayout(sectors, 1)
	local fav1, s12 = places[1], places[3]
	Check("[ROUE] places des icônes : favori au milieu de la couronne intérieure, parts au milieu de leur arc",
		#places == 3 + 5 + 1 + 1 and fav1.part == "fav1" and fav1.angle == 0 and fav1.radius == 58
		and s12.part == "s1_2" and math.abs(s12.angle - 336) < 1e-9 and s12.radius == 119)
	Check("[ROUE] premier réglage : contenu par défaut sans rien dire", #said == 0)

	-- bêta 4 : un nouveau totem entre toujours (plus de plafond), proposé seulement si le réglage est coupé
	known[3599] = nil
	known[6363] = nil
	local cfg = NS:ShamanWheelConfig()
	known[8190] = true                         -- Magma (Feu : 1 -> 2)
	local s1 = NS:ShamanWheelSettle(true)
	known[8227] = true                         -- Langue de feu (Feu : 2 -> 3)
	local s2 = NS:ShamanWheelSettle(true)
	known[8181] = true                         -- Résistance au Givre : Feu en a trois
	local s3 = NS:ShamanWheelSettle(true)
	NS:DB().shamanWheelAutoAdd = false
	known[5394] = true                         -- Guérisseur (Eau, jamais réglée : défaut)
	known[8166] = true
	local s4 = NS:ShamanWheelSettle(true)
	known[8170] = true                         -- Purification des maladies : réglage coupé
	local s5 = NS:ShamanWheelSettle(true)
	NS:DB().shamanWheelAutoAdd = nil
	Check("[ROUE] nouveau totem : entre toujours (plus de plafond par élément), élément neuf = tout ce qui est appris, réglage coupé = proposé",
		cfg.on.fire.magma and cfg.on.fire.flametongue and cfg.on.fire.frostres and #s1 == 1 and #s2 == 1
		and #s3 == 1 and s3[1]:find(NS.L.SHAMAN_WHEEL_ADDED:sub(1, 10), 1, true) ~= nil and cfg.on.water.healing
		and cfg.on.water.poison and #s4 == 0 and not cfg.on.water.disease and #s5 == 1
		and s5[1]:find("/r2q roue", 1, true) ~= nil, table.concat(s3, "|"))
	-- les bêtas 1 à 3 plafonnaient à trois : les totems vus et laissés dehors entrent une fois
	local old = { on = { earth = { stoneskin = true } }, fav = { earth = "stoneskin" },
		seen = { strength = true, stoneskin = true, earthbind = true, tremor = true, stoneclaw = true } }
	_G.Ready2QuestCharDB = { wheel = old }
	NS:ShamanWheelSettle(true)
	local migrated = old.on.earth.strength and old.on.earth.stoneclaw and old.v == 2
	old.on.earth.strength = nil
	NS:ShamanWheelSettle(true)
	Check("[ROUE] reprise des bêtas 1 à 3 : les totems laissés dehors entrent une fois ; décochés ensuite, ils restent dehors",
		migrated and not old.on.earth.strength)
	_G.Ready2QuestCharDB = { wheel = cfg }
	-- la page : décocher le favori fait passer le suivant ; le rond choisit le favori
	NS:ShamanWheelToggle("earth", "strength")
	local favAfter = cfg.fav.earth
	NS:ShamanWheelToggle("earth", "earthbind", true)
	Check("[ROUE] page : décocher le favori, le suivant le devient ; le rond choisit le favori (et coche)",
		favAfter == "stoneskin" and cfg.fav.earth == "earthbind" and not cfg.on.earth.strength)
	NS:ShamanWheelToggle("earth", "strength")
	local content = NS:ShamanWheelContent()
	Check("[ROUE] contenu réglé : ordre d'utilité gardé, favori choisi", content[1].totems[1].key == "strength"
		and content[1].fav.key == "earthbind")

	-- bêta 8 : l'Appel des éléments au centre (connu), à la place du Rappel
	NS:DB().shamanWheelCenter = "call"
	local oc1 = NS:ShamanWheelAttributes(content, 1)
	known[66842] = true
	local oc2, bc2 = NS:ShamanWheelAttributes(content, 1)
	known[66842] = nil
	NS:DB().shamanWheelCenter = nil
	Check("[ROUE] centre : l'Appel des éléments au réglage, s'il est appris (même part « recall » pour l'extrait)",
		oc1.center == nil and oc2.center == "recall" and bc2["spell-recall"] == "Totem 66842")
	-- relâcher au centre : le Rappel totémique (connu)
	NS:DB().shamanWheelCenter = "recall"
	local o1 = NS:ShamanWheelAttributes(content, 1)
	known[36936] = true
	local o2, b2 = NS:ShamanWheelAttributes(content, 1)
	NS:DB().shamanWheelCenter = nil
	local reader = NS.ShamanWheelAttrReader(o2)
	Check("[ROUE] relâcher au centre : rien, ou le Rappel totémique s'il est appris",
		o1.center == nil and o2.center == "recall" and b2["spell-recall"] == "Totem 36936"
		and NS.ShamanWheelPick(0, 10, reader) == "recall" and NS.ShamanWheelPick(0, 10, NS.ShamanWheelAttrReader(o1)) == false)

	-- le totem déjà posé : déduit des lancers en combat, puis passé sa durée
	local now = 100
	_G.GetTime = function() return now end
	inCombat = true
	local cast = NS:ShamanTotemCast("player", "x", 8154)
	local posed = NS:ShamanPlaced("earth")
	now = 100 + 301
	local gone = NS:ShamanPlaced("earth")
	inCombat = false
	Check("[ROUE] totem déjà posé : en combat d'après le lancer, oublié après sa durée", cast and posed == "stoneskin" and gone == nil)

	-- la plaque : nom, élément, effet en quelques mots
	local name, sub = NS:ShamanWheelPlateText({ element = "earth", fav = true, totem = { key = "stoneskin", name = "Totem X" } })
	Check("[ROUE] plaque : nom ; « Favori » en tête, puis l'élément et l'effet", name == "Totem X"
		and sub:find(NS.L.SHAMAN_WHEEL_FAV_TITLE, 1, true) == 1 and sub:find("Terre", 1, true) ~= nil
		and sub:find(NS.L.SHAMAN_FX_stoneskin, 1, true) ~= nil)
	local missing = {}
	for _, element in ipairs(NS.SHAMAN_ELEMENTS) do
		for _, totem in ipairs(NS.SHAMAN_TOTEMS[element]) do
			if NS.L["SHAMAN_FX_" .. totem.key] == "SHAMAN_FX_" .. totem.key or not NS.STRINGS_TABLES.es["SHAMAN_FX_" .. totem.key] then
				missing[#missing + 1] = totem.key
			end
		end
	end
	Check("[ROUE] chaque totem a son effet en quelques mots, en français, anglais et espagnol", #missing == 0,
		table.concat(missing, ","))

	known = {}
	_G.Ready2QuestCharDB = nil
	Check("[ROUE] aucun totem appris : aucun secteur", #NS:ShamanWheelContent() == 0)
end

-- ---------------------------------------------------------------------------
-- 3. Les cadres sécurisés, le combat, la touche
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : la roue, cadres sécurisés")
	local wheel = NS.shamanWheel
	wheel.button, wheel.owner = nil, nil
	_G.SecureHandlerWrapScript = nil
	Check("[ROUE] sans les gestionnaires sécurisés : rien n'est créé", NS:ShamanWheelBuild() == nil)
	local wrapped
	_G.SecureHandlerWrapScript = function(frame, script, header, pre) wrapped = { frame = frame, script = script, header = header, pre = pre } end
	local savedCreate = _G.CreateFrame
	local made = {}
	_G.CreateFrame = function(kind, name, parent, template)
		local f = savedCreate(kind, name, parent)
		f.template, f.attrs, f.clicks = template, {}, nil
		function f:SetAttribute(k, v) self.attrs[k] = v end
		function f:GetAttribute(k) return self.attrs[k] end
		function f:RegisterForClicks(...) self.clicks = { ... } end
		f.HookScript = f.HookScript or function() end
		made[#made + 1] = f
		return f
	end
	local refs = {}
	local savedRef = rawget(_G, "SecureHandlerSetFrameRef")
	_G.SecureHandlerSetFrameRef = function(frame, name, target) refs[#refs + 1] = { frame, name, target } end
	local w = NS:ShamanWheelBuild()
	_G.SecureHandlerSetFrameRef = savedRef
	_G.CreateFrame = savedCreate
	local catcher = w and w.catcher
	Check("[ROUE] bêta 6 : un cadre plein écran prend le clic droit (bouton droit seul, caché au repos), relié au bouton et au cadre d'en-tête",
		catcher and catcher.template == "SecureHandlerClickTemplate" and catcher.clicks[1] == "RightButtonDown"
		and not catcher:IsShown() and type(catcher.attrs._onclick) == "string"
		and catcher.attrs._onclick:find("cancelled", 1, true) ~= nil and #refs == 2 and refs[1][2] == "wheel"
		and refs[2][2] == "cancel")
	local button, owner = w and w.button, w and w.owner
	Check("[ROUE] un bouton sécurisé nommé (raccourci CLICK), appui et relâchement, action au relâchement ; l'extrait enveloppe son clic",
		button and button.template == "SecureActionButtonTemplate" and owner.template == "SecureHandlerBaseTemplate"
		and button.attrs.useOnKeyDown == false and button.clicks[1] == "AnyUp" and button.clicks[2] == "AnyDown"
		and wrapped and wrapped.frame == button and wrapped.script == "OnClick" and wrapped.header == owner
		and wrapped.pre == NS.SHAMAN_WHEEL_SNIPPET and NS.SHAMAN_WHEEL_BINDING == "CLICK Ready2QuestTotemWheel:LeftButton")
	known = { [8071] = true }
	items = { [5175] = 1 }
	_G.Ready2QuestCharDB = nil
	inCombat = true
	local inFight = NS:ShamanWheelRefresh()
	local untouched = owner.attrs.sectors == nil and wheel.pending == true
	inCombat = false
	local after = NS:ShamanWheelRefresh()
	Check("[ROUE] en combat : aucun attribut posé, la mise à jour attend la fin du combat",
		inFight == false and untouched and after == true and wheel.pending == nil and owner.attrs.sectors == 1
		and button.attrs["spell-fav1"] == "Totem 8071")
	NS:DB().shamanWheel = false
	NS:ShamanWheelRefresh()
	local off = owner.attrs.sectors
	NS:DB().shamanWheel = nil
	NS:ShamanWheelRefresh()
	Check("[ROUE] roue coupée : aucun secteur (la touche ne fait rien)", off == 0 and owner.attrs.sectors == 1)
	local xml = ReadFile("Ready2Quest/Bindings.xml") or ""
	Check("[ROUE] raccourci dans le menu du jeu (Bindings.xml, section Ready2Quest) avec son nom",
		xml:find('name="CLICK Ready2QuestTotemWheel:LeftButton"', 1, true) ~= nil and xml:find('header="READY2QUEST"', 1, true) ~= nil
		and _G["BINDING_NAME_CLICK Ready2QuestTotemWheel:LeftButton"] == NS.L.BIND_SHAMAN_WHEEL
		and _G.BINDING_HEADER_READY2QUEST == "Ready2Quest")
	wheel.button, wheel.owner = nil, nil
end

-- ---------------------------------------------------------------------------
-- 4. Les couleurs d'élément et la sonde
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : contraste et sonde")
	local function Lum(c)
		local function ch(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
		return 0.2126 * ch(c[1]) + 0.7152 * ch(c[2]) + 0.0722 * ch(c[3])
	end
	local function Ratio(a, b)
		local la, lb = Lum(a), Lum(b)
		if la < lb then la, lb = lb, la end
		return (la + 0.05) / (lb + 0.05)
	end
	local Theme = NS.Theme
	local low = 99
	for _, key in ipairs({ "earth", "fire", "water", "air" }) do low = math.min(low, Ratio(Theme.ELEMENT[key], Theme.INK)) end
	Check("[ROUE] contraste sur la plaque (encre du thème) : éléments, titre et texte au-dessus de 4,5",
		low >= 4.5 and Ratio(Theme.PARCHMENT, Theme.INK) >= 4.5 and Ratio(Theme.TEXT, Theme.INK) >= 4.5, string.format("%.2f", low))

	-- la sonde : tout secret, puis rien n'existe
	local printed = {}
	local savedPrint = NS.Print
	NS.Print = function(_, msg) printed[#printed + 1] = tostring(msg) end
	_G.issecretvalue = function(v) return v ~= nil end
	_G.GetTotemInfo = function() return true, "x", 1, 2, 3, 4, 5 end
	_G.GetTotemTimeLeft = function() return 12 end
	_G.C_Secrets = { HasSecretRestrictions = function() return true end, ShouldTotemSlotBeSecret = function() return true end }
	known = { [8071] = true }
	local ok1, err1 = pcall(NS.ShamanDiag, NS, "test")
	local secretLine = table.concat(printed, "\n")
	_G.issecretvalue, _G.GetTotemInfo, _G.GetTotemTimeLeft, _G.C_Secrets = nil, nil, nil, nil
	_G.C_Spell, _G.C_Item = nil, nil
	printed = {}
	local ok2, err2 = pcall(NS.ShamanDiag, NS, "test")
	NS.Print = savedPrint
	Check("[CHAMANE] la sonde ne lève aucune erreur quand tout est secret, ni quand rien n'existe ; elle dit « secret »",
		ok1 and ok2 and secretLine:find("secret", 1, true) ~= nil and secretLine:find("slot 2 (earth)", 1, true) ~= nil,
		tostring(err1) .. " / " .. tostring(err2))

	-- /r2q diag chamane passe par la sonde
	local probed
	local savedDiag, savedArm = NS.ShamanDiag, NS.ShamanProbeArm
	NS.ShamanDiag = function() probed = true end
	NS.ShamanProbeArm = function() end
	NS:HandleCommand("diag chamane")
	NS.ShamanDiag, NS.ShamanProbeArm = savedDiag, savedArm
	Check("[CHAMANE] /r2q diag chamane lance la sonde", probed == true)
end

-- ---------------------------------------------------------------------------
-- 4b. Bêta 4 : l'habit du jeu, la case visée éclairée par un balayage figé,
-- les rayons qui suivent la case la plus étroite ; repli au trait
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : la roue, sélection (bêta 4)")
	-- rayons : 4 totems par élément à 4 éléments -> inchangé ; 5 -> 155 ; 6 -> 179
	local function Sectors(n, k)
		local list = {}
		for q = 1, n do
			local totems = {}
			for i = 1, k do totems[i] = { key = "t" .. q .. i, name = "T" } end
			list[q] = { element = NS.SHAMAN_ELEMENTS[q], totems = totems, fav = totems[1] }
		end
		return list
	end
	local _, r4 = NS:ShamanWheelRadii(Sectors(4, 4))
	local i5, r5 = NS:ShamanWheelRadii(Sectors(4, 5))
	local i6, r6 = NS:ShamanWheelRadii(Sectors(4, 6))
	local overlap = {}
	for n = 1, 4 do
		for k = 1, 6 do
			local sectors = Sectors(n, k)
			local rIcon = NS:ShamanWheelRadii(sectors)
			local narrow = (360 / n) / k
			if n * k > 1 and 2 * rIcon * math.sin(math.rad(math.min(narrow, 179) / 2)) < NS.SHAMAN_WHEEL.icon + 4 - 1e-6 then
				overlap[#overlap + 1] = n .. "x" .. k
			end
		end
	end
	Check("[ROUE] rayons : la couronne du bord grandit avec la case la plus étroite (152, 155, 179) ; aucune icône ne chevauche sa voisine",
		r4 == 152 and r5 == 155 and math.abs(i5 - 121.5) < 0.5 and r6 == 179 and math.abs(i6 - 145.6) < 0.2 and #overlap == 0,
		r4 .. " " .. r5 .. " " .. r6 .. " " .. table.concat(overlap, ","))

	-- l'habit du jeu et le balayage (cadres Cooldown simulés)
	local savedTex, savedCreate, savedTime = rawget(_G, "C_Texture"), _G.CreateFrame, rawget(_G, "GetTime")
	_G.C_Texture = { GetAtlasInfo = function() return { width = 1 } end }
	_G.GetTime = function() return 1000 end
	_G.CreateFrame = function(kind, ...)
		local f = savedCreate(kind == "Cooldown" and "Frame" or kind, ...)
		if kind == "Cooldown" then
			f.kind = "Cooldown"
			function f:SetSwipeTexture(t) self.swipe = t end
			function f:SetSwipeColor(...) self.swipeColor = { ... } end
			function f:SetReverse(v) self.reverse = v end
			function f:SetDrawEdge() end
			function f:SetDrawBling() end
			function f:SetHideCountdownNumbers(v) self.noNumbers = v end
			function f:Pause() self.paused = true end
			function f:SetCooldown(start, duration) self.start, self.duration = start, duration end
		end
		return f
	end
	local two = { { element = "earth", totems = { { key = "a", name = "A" }, { key = "b", name = "B" }, { key = "c", name = "C" } } },
		{ element = "fire", totems = { { key = "d", name = "D" } } } }
	two[1].fav, two[2].fav = two[1].totems[1], two[2].totems[1]
	local canvas = NS:ShamanWheelCanvas(UIParent)
	NS:ShamanWheelPaint(canvas, two, 1)
	local art = canvas.art
	local ringOk = canvas.hasArt and canvas.hasLight and art.ring.atlas == "specdial_outer_titanlinering"
		and math.abs(art.ring:GetWidth() - 2 * (152 + 5) / 0.998) < 1e-6 and art.disc:GetWidth() > 300
		and canvas.lightOut.swipe:find("roue_part_ext", 1, true) and canvas.lightOut.reverse == true
		and canvas.lightOut.noNumbers == true and canvas.lightOut.noCooldownCount == true
	-- totem visé : s1_2 (Terre, 3 parts sur 180° : -30 à 30)
	NS:ShamanWheelFocus(canvas, "s1_2", false)
	local out, inn = canvas.lightOut, canvas.lightIn
	local icon
	for _, i in ipairs(canvas.icons) do if i.place and i.place.part == "s1_2" then icon = i end end
	local totemLit = out:IsShown() and not inn:IsShown() and math.abs(out.rotation + math.rad(330)) < 1e-9
		and math.abs((1000 - out.start) / out.duration - 60 / 360) < 1e-9 and out.paused
		and math.abs(icon:GetWidth() - 34 * 1.18) < 1e-6 and icon.halo:IsShown() and art.pointer:IsShown()
		and canvas.lines.focus.used == 2
	-- favori visé : fav1 (secteur de 180° : -90 à 90) ; la lumière du milieu
	NS:ShamanWheelFocus(canvas, "fav1", false)
	local favLit = inn:IsShown() and not out:IsShown() and math.abs(inn.rotation + math.rad(270)) < 1e-9
		and math.abs((1000 - inn.start) / inn.duration - 0.5) < 1e-9 and canvas.plate.sub:GetText():find(NS.L.SHAMAN_WHEEL_FAV_TITLE, 1, true) == 1
		and math.abs(icon:GetWidth() - 34) < 1e-6
	-- le centre : aucune lumière, la croix s'allume, la plaque dit « Annuler »
	NS:ShamanWheelFocus(canvas, "center", false)
	local centerOk = not out:IsShown() and not inn:IsShown() and art.close:IsShown() and not art.pointer:IsShown()
		and canvas.plate.name:GetText() == NS.L.SHAMAN_WHEEL_CANCEL
	-- un seul élément, favori : le tour entier (presque : 99,99 %)
	local one = { two[1] }
	NS:ShamanWheelPaint(canvas, one, 1)
	NS:ShamanWheelFocus(canvas, "fav1", false)
	local full = math.abs((1000 - inn.start) / inn.duration - 0.9999) < 1e-9
	_G.CreateFrame, _G.GetTime = savedCreate, savedTime
	-- sans atlas : le dessin au trait (contour de la part)
	_G.C_Texture = nil
	local plain = NS:ShamanWheelCanvas(UIParent)
	NS:ShamanWheelPaint(plain, two, 1)
	NS:ShamanWheelFocus(plain, "s1_2", false)
	_G.C_Texture = savedTex
	Check("[ROUE] habit du jeu : bord doré réduit à 5 points par notre disque, lumières par balayage figé (pas de chiffres, OmniCC écarté)", ringOk)
	Check("[ROUE] totem visé : sa case seule éclairée (rotation = début de la case, sens inverse des aiguilles comme vu en jeu ; part = sa largeur), deux traits, icône +18 %, halo, flèche",
		totemLit, tostring(out.rotation) .. " " .. tostring(out.start))
	Check("[ROUE] favori visé : la lumière du milieu, « Favori » en tête de la plaque ; l'icône du totem revient à sa taille", favLit)
	Check("[ROUE] centre visé : aucune lumière, la croix s'allume, « Annuler » sur la plaque", centerOk)
	Check("[ROUE] un seul élément : le favori balaie le tour entier (99,99 %)", full)
	Check("[ROUE] sans atlas : le dessin au trait (contour de la part visée)", not plain.hasArt and plain.lines.focus
		and plain.lines.focus.used > 4)
end

-- ---------------------------------------------------------------------------
-- 4c. Bêta 8 : les raccourcis de la couronne du milieu (quatre places fixes :
-- un Appel, le Rappel totémique, le favori d'un élément, ou rien)
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : la roue, raccourcis de la couronne du milieu (bêta 8)")
	-- la géométrie : quatre quarts fixes, pour l'extrait sécurisé comme pour l'affichage
	local all = Attrs(3, { 5, 1, 1 }, { quick = true, quick1 = true, quick2 = true, quick3 = true, quick4 = true, still = 8 })
	local reader = NS.ShamanWheelAttrReader(all)
	local bad, n = {}, 0
	for step = 0, 719 do
		local angle = step / 2 + 0.13
		local dx, dy = 58 * math.sin(math.rad(angle)), 58 * math.cos(math.rad(angle))
		local want = "quick" .. (math.floor(((angle + 45) % 360) / 90) + 1)
		local _, secure = Gesture(all, 0.5, 0.5, dx, dy)
		local shown = NS.ShamanWheelPick(dx, dy, reader, dx, dy)
		n = n + 1
		if secure ~= want or shown ~= want then bad[#bad + 1] = angle .. ":" .. tostring(secure) .. "/" .. tostring(shown) end
	end
	Check("[ROUE] raccourcis : la couronne du milieu se lit par quarts fixes (haut, droite, bas, gauche), l'extrait comme l'affichage, 720 angles",
		#bad == 0 and n == 720, table.concat(bad, " ", 1, math.min(#bad, 5)))
	local some = NS.ShamanWheelAttrReader(Attrs(4, { 3, 3, 3, 3 }, { quick = true, quick1 = true, quick3 = true, center = "recall" }))
	local P = function(angle, dist)
		return NS.ShamanWheelPick(dist * math.sin(math.rad(angle)), dist * math.cos(math.rad(angle)), some)
	end
	Check("[ROUE] raccourcis : une place vide ne lance rien ; frontières à 45° ; le centre et la couronne du bord ne changent pas",
		P(0, 58) == "quick1" and P(90, 58) == false and P(180, 58) == "quick3" and P(270, 58) == false
		and P(44, 58) == "quick1" and P(46, 58) == false and P(0, 10) == "recall" and P(0, 119) == "s1_2" and P(90, 119) == "s2_2")

	-- le contenu : par défaut rien ne change ; premier passage ; places vides
	_G.C_Spell = { GetSpellName = function(id) return "Totem " .. id end, GetSpellTexture = function(id) return 1000 + id end }
	_G.C_Item = { GetItemCount = function(id) return items[id] end }
	known = { [8075] = true, [8071] = true, [3599] = true, [5394] = true, [66842] = true, [36936] = true }
	items = { [5175] = 1, [5176] = 1, [5177] = 1 }
	_G.Ready2QuestCharDB = nil
	NS:ShamanWheelSettle(true)
	local sectors = NS:ShamanWheelContent()        -- Terre (2 totems), Feu, Eau
	local o0, b0, q0 = NS:ShamanWheelAttributes(sectors, 1)
	Check("[ROUE] raccourcis : par défaut un favori par élément (aucun attribut de raccourci)",
		#sectors == 3 and q0 == nil and o0.quick == nil and o0.quick1 == nil and b0["type-quick1"] == nil)
	local printed = {}
	local savedPrint = NS.Print
	NS.Print = function(_, msg) printed[#printed + 1] = tostring(msg) end
	local hinted = NS:ShamanWheelQuickHint()
	local again = NS:ShamanWheelQuickHint()
	NS.Print = savedPrint
	Check("[ROUE] raccourcis : l'Appel ou le Rappel appris, la page est proposée une fois par personnage",
		hinted == true and again == false and #printed == 1 and printed[1] == NS.L.SHAMAN_WHEEL_QUICK_HINT)
	NS:ShamanWheelSetInner("quick")
	local cfg = NS:ShamanWheelConfig()
	local o1, b1, q1 = NS:ShamanWheelAttributes(sectors, 1)
	Check("[ROUE] raccourcis, premier passage : en haut l'Appel des éléments, en bas le Rappel totémique, à droite le favori du Feu, à gauche celui de l'Eau (pas encore d'Air)",
		cfg.inner == "quick" and cfg.quick[1] == "call1" and cfg.quick[2] == "fav:fire" and cfg.quick[3] == "recall"
		and cfg.quick[4] == "fav:water" and o1.quick == true and o1.quick1 and o1.quick2 and o1.quick3 and o1.quick4
		and b1["type-quick1"] == "spell" and b1["spell-quick1"] == "Totem 66842" and b1["spell-quick3"] == "Totem 36936"
		and b1["spell-quick2"] == "Totem 3599" and b1["spell-quick4"] == "Totem 5394" and b1["spell-fav1"] == "Totem 8075"
		and q1[1].kind == "call" and q1[1].page == 1 and q1[3].kind == "recall" and q1[2].kind == "fav" and q1[2].element == "fire")
	NS:ShamanWheelSetQuick(2, "call2")             -- pas appris
	NS:ShamanWheelSetQuick(4, "fav:air")           -- aucun totem d'Air
	local o2, b2, q2 = NS:ShamanWheelAttributes(sectors, 1)
	items[5177] = 0                                -- objet-totem de l'Eau absent
	NS:ShamanWheelSetQuick(4, "fav:water")
	local o3, b3, q3 = NS:ShamanWheelAttributes(NS:ShamanWheelContent(), 1)
	items[5177] = 1
	Check("[ROUE] raccourcis : un Appel pas appris, le favori d'un élément sans totem ou sans son objet-totem : la place reste vide",
		o2.quick2 == nil and b2["type-quick2"] == nil and q2[2].kind == "call" and not q2[2].usable and o2.quick4 == nil
		and q2[4].kind == nil and o3.quick4 == nil and q3[4].kind == "fav" and q3[4].locked == true and b3["spell-quick4"] == nil
		and NS:ShamanWheelSetQuick(5, "call1") == false and NS:ShamanWheelSetQuick(1, "n'importe quoi") == false
		and cfg.quick[1] == "call1")
	NS:ShamanWheelSetQuick(2, "fav:fire")
	known[8190] = true                             -- Magma : le favori du Feu change
	NS:ShamanWheelSettle(true)
	NS:ShamanWheelToggle("fire", "magma", true)
	local _, b4 = NS:ShamanWheelAttributes(NS:ShamanWheelContent(), 1)
	NS:ShamanWheelSetInner("fav")
	local o5 = NS:ShamanWheelAttributes(NS:ShamanWheelContent(), 1)
	local keptOff = cfg.inner == nil and cfg.quick[2] == "fav:fire"
	NS:ShamanWheelSetInner("quick")
	Check("[ROUE] raccourcis : une place « favori » suit le favori de son élément ; revenir aux favoris ne perd pas les places",
		b4["spell-quick2"] == "Totem 8190" and o5.quick == nil and keptOff and cfg.inner == "quick" and cfg.quick[1] == "call1"
		and cfg.quick[4] == "fav:water")

	-- la barre de totems du jeu : ce qu'un Appel posera (Terre, Feu, Eau, Air), relu hors combat seulement
	local savedBar = rawget(_G, "C_ActionBar")
	local barReads = 0
	_G.C_ActionBar = { GetMultiCastBarIndex = function() return 12 end,
		GetActionTexture = function(action) barReads = barReads + 1; return ({ [133] = 901, [134] = 902, [135] = 903 })[action] end }
	local set = NS:ShamanCallSet(1)
	inCombat = true
	local readsBefore = barReads
	local inFight = NS:ShamanCallSet(1)
	inCombat = false
	_G.C_ActionBar = nil
	local unread = NS:ShamanCallSet(1)
	local never = NS:ShamanCallSet(3)
	Check("[ROUE] un Appel : ses totems lus dans la barre de totems du jeu (Terre, Feu, Eau, Air ; emplacement vide sauté) ; en combat ou sans réponse, la dernière lecture",
		#set == 3 and set[1] == 902 and set[2] == 901 and set[3] == 903 and inFight == set and barReads == readsBefore
		and unread == set and #never == 0)

	-- le dessin : quatre places au milieu, plus de favori par secteur
	local savedTex, savedCreate, savedTime = rawget(_G, "C_Texture"), _G.CreateFrame, rawget(_G, "GetTime")
	_G.C_Texture = { GetAtlasInfo = function() return { width = 1 } end }
	_G.GetTime = function() return 1000 end
	_G.CreateFrame = function(kind, ...)
		local f = savedCreate(kind == "Cooldown" and "Frame" or kind, ...)
		if kind == "Cooldown" then
			function f:SetSwipeTexture() end
			function f:SetSwipeColor() end
			function f:Pause() end
			function f:SetCooldown(start, duration) self.start, self.duration = start, duration end
		end
		return f
	end
	_G.C_ActionBar = { GetMultiCastBarIndex = function() return 12 end,
		GetActionTexture = function(action) return ({ [133] = 901, [134] = 902, [135] = 903 })[action] end }
	sectors = NS:ShamanWheelContent()              -- Terre 2, Feu 2 (favori Magma), Eau 1
	local attrs, _, quick = NS:ShamanWheelAttributes(sectors, 1)
	local plain = NS:ShamanWheelCanvas(UIParent)
	NS:ShamanWheelPaint(plain, sectors, 1)
	local linesFav = plain.lines.base.used
	local canvas = NS:ShamanWheelCanvas(UIParent)
	NS:ShamanWheelPaint(canvas, sectors, 1, quick)
	local byPart, favParts = {}, 0
	for _, icon in ipairs(canvas.icons) do
		if icon:IsShown() and icon.place then
			byPart[icon.place.part] = icon
			if icon.place.part:sub(1, 3) == "fav" then favParts = favParts + 1 end
		end
	end
	local call, fire, recall, water = byPart.quick1, byPart.quick2, byPart.quick3, byPart.quick4
	local minis = 0
	for _, mini in ipairs(call and call.minis or {}) do if mini:IsShown() then minis = minis + 1 end end
	local mx, my = 0, 0
	if call and call.minis[2] then _, _, _, mx, my = call.minis[2]:GetPoint() end
	Check("[ROUE] raccourcis, dessin : quatre places au milieu (plus de favori par secteur) ; l'Appel plus petit, plus près du centre, avec en petit les totems qu'il posera ; le Rappel sans bande d'élément ; un favori comme avant",
		favParts == 0 and call and fire and recall and water and math.abs(call:GetWidth() - 30) < 1e-6 and call.place.radius == 50
		and call.place.count == 3 and minis == 3 and call.minis[1].texture == 902 and math.abs(mx) < 1e-6 and math.abs(my - 74) < 1e-6
		and math.abs(recall:GetWidth() - 34) < 1e-6 and not recall.band:IsShown() and recall.place.angle == 180
		and math.abs(fire:GetWidth() - 38) < 1e-6 and fire.band:IsShown() and fire.place.angle == 90 and fire.place.fav == true
		and fire.place.totem.key == "magma" and water.place.angle == 270 and canvas.lines.base.used == linesFav + 4,
		tostring(favParts) .. " " .. tostring(minis) .. " " .. tostring(mx) .. "," .. tostring(my) .. " " .. tostring(canvas.lines.base.used) .. "/" .. tostring(linesFav))
	-- l'Appel visé : son quart (de 315° à 45°) par la lumière du milieu, la plaque dit ce qu'il fait
	local inn, out = canvas.lightIn, canvas.lightOut
	NS:ShamanWheelFocus(canvas, "quick1", false)
	local callLit = inn:IsShown() and not out:IsShown() and math.abs(inn.rotation + math.rad(315)) < 1e-9
		and math.abs((1000 - inn.start) / inn.duration - 0.25) < 1e-9 and math.abs(call:GetWidth() - 30 * 1.18) < 1e-6
		and canvas.plate.name:GetText() == "Totem 66842" and canvas.plate.sub:GetText() == NS:F("SHAMAN_WHEEL_CALL_SUB", 3)
	NS:ShamanWheelFocus(canvas, "quick3", false)
	local recallLit = math.abs(inn.rotation + math.rad(135)) < 1e-9 and canvas.plate.name:GetText() == "Totem 36936"
		and canvas.plate.sub:GetText() == NS.L.SHAMAN_WHEEL_RECALL_SUB
	NS:ShamanWheelFocus(canvas, "quick2", false)
	local favLit = canvas.plate.name:GetText() == "Totem 8190" and canvas.plate.sub:GetText():find(NS.L.SHAMAN_WHEEL_FAV_TITLE, 1, true) == 1
	Check("[ROUE] raccourcis, place visée : son quart seul éclairé par la lumière du milieu, icône +18 % ; plaque : l'Appel (totems posés, 3 s sans bouger), le Rappel, le favori",
		callLit and recallLit and favLit, tostring(inn.rotation) .. " " .. tostring(canvas.plate.sub:GetText()))
	-- une place vide : zone d'annulation pour l'affichage ; tenue depuis la page, son quart s'éclaire quand même
	NS:ShamanWheelSetQuick(4, "none")
	attrs, _, quick = NS:ShamanWheelAttributes(sectors, 1)
	NS:ShamanWheelPaint(canvas, sectors, 1, quick)
	local part, zone = NS:ShamanWheelPartAt(-58, 0, attrs, -58, 0)
	NS:ShamanWheelFocus(canvas, "quick4", true)
	Check("[ROUE] raccourcis, place vide : l'affichage dit « Annuler » ; montrée depuis la page, son quart s'éclaire (de 225° à 315°), sans plaque",
		part == "center" and zone == true and attrs.quick4 == nil and inn:IsShown() and math.abs(inn.rotation + math.rad(225)) < 1e-9
		and not canvas.plate:IsShown())
	_G.CreateFrame, _G.GetTime, _G.C_Texture = savedCreate, savedTime, savedTex

	-- la page : la rangée « Couronne du milieu » et une liste par place
	_G.UnitLevel = function() return 22 end
	local family = NS:ClassFamily()
	local page = CreateFrame("Frame", nil, UIParent)
	local ok, block = pcall(family.tabs[1].build, NS, page, 700)
	if ok and type(block) == "table" then
		local inner, slots = block.innerRow.dropdown, block.slots
		local shownQuick = inner:GetValue() == "quick" and slots[1]:IsShown() and not block.stripNote:IsShown()
			and slots[1].dropdown:GetValue() == "call1" and slots[3].dropdown:GetValue() == "recall" and slots[4].dropdown:GetValue() == "none"
		local refused = slots[2].dropdown:Choose("call2")          -- pas appris : grisé avec son niveau
		local hint
		for _, entry in ipairs(slots[2].dropdown.options) do if entry.value == "call2" then hint = entry.hint end end
		local air
		for _, entry in ipairs(slots[2].dropdown.options) do if entry.value == "fav:air" then air = entry end end
		slots[4].dropdown:Choose("fav:water")
		local chosen = cfg.quick[4] == "fav:water" and block.preview.attrs.quick4 == true
		inner:Choose("fav")
		local backFav = cfg.inner == nil and not slots[1]:IsShown() and block.stripNote:IsShown() and block.preview.attrs.quick == nil
		inner:Choose("quick")
		Check("[ROUE] page : « Couronne du milieu » (un favori par élément, mes raccourcis) et une liste par place ; un sort pas appris ou un élément sans totem grisé avec son niveau ; la page tient toujours sans défiler",
			shownQuick and refused == false and hint == "niv. 30" and air and air.disabled == true and air.hint == "niv. 30" and chosen
			and backFav and cfg.inner == "quick" and #slots[1].dropdown.options == #NS.SHAMAN_QUICK_CHOICES and block:GetHeight() <= 458,
			tostring(shownQuick) .. " " .. tostring(refused) .. " " .. tostring(hint) .. " " .. tostring(chosen) .. " " .. tostring(backFav)
			.. " " .. tostring(block:GetHeight()))
	else
		Check("[ROUE] page : « Couronne du milieu » et une liste par place", false, tostring(block))
	end
	NS.shamanWheelBlock = nil
	_G.C_ActionBar = savedBar

	-- les textes neufs existent en espagnol
	local missing = {}
	for _, key in ipairs({ "SHAMAN_WHEEL_CALL2", "SHAMAN_WHEEL_CALL3", "SHAMAN_WHEEL_CALL_SUB", "SHAMAN_WHEEL_CALL_SUB1",
		"SHAMAN_WHEEL_CALL_SUB0", "SHAMAN_WHEEL_RECALL_SUB", "SHAMAN_WHEEL_QUICK_HINT", "OPT_SHAMAN_WHEEL_INNER",
		"OPT_SHAMAN_WHEEL_INNER_DESC", "OPT_SHAMAN_WHEEL_INNER_FAV", "OPT_SHAMAN_WHEEL_INNER_QUICK", "OPT_SHAMAN_WHEEL_QUICK_NONE",
		"OPT_SHAMAN_WHEEL_QUICK_FAV", "OPT_SHAMAN_WHEEL_QUICK_OFF" }) do
		if NS.L[key] == key or not NS.STRINGS_TABLES.es[key] then missing[#missing + 1] = key end
	end
	Check("[ROUE] raccourcis : chaque texte neuf existe en français, anglais et espagnol", #missing == 0, table.concat(missing, ","))
	known = {}
	_G.Ready2QuestCharDB = nil
end

-- ---------------------------------------------------------------------------
-- 5. La page Ma classe › Roue des totems
-- ---------------------------------------------------------------------------
do
	Say("-- chamane : la page de réglage")
	known = { [8071] = true, [2484] = true, [5730] = true }
	items = { [5175] = 1 }
	_G.C_Spell = { GetSpellName = function(id) return "Totem " .. id end, GetSpellTexture = function(id) return 1000 + id end }
	_G.C_Item = { GetItemCount = function(id) return items[id] end }
	_G.UnitLevel = function() return 9 end
	_G.Ready2QuestCharDB = nil
	NS:ShamanWheelSettle(true)
	local family = NS:ClassFamily()
	local page = CreateFrame("Frame", nil, UIParent)
	local ok, block = pcall(family.tabs[1].build, NS, page, 700)
	-- la vue des réglages fait 466 de haut (socle, Options.lua : 680 - 2 - 56 - 12 - 100 - 32 - 12) et le socle compte 8 sous
	-- un bloc : au-delà de 458 l'ascenseur apparaît, au-delà de 467 le bloc entier est masqué
	Check("[ROUE] page : famille « Ma classe » (interrupteur de la roue, onglet construit), le bloc tient sans ascenseur (458 de haut au plus)",
		ok and family.id == "classe" and family.power == "shamanWheel" and type(block) == "table"
		and block:GetHeight() <= 458 and block:GetWidth() == 700, tostring(ok and block:GetHeight() or block))
	if ok and type(block) == "table" then
		local earth = block.columns[1]
		local rows = earth.rows
		-- ordre d'utilité : Force de la Terre (niveau 10, pas apprise), Peau de pierre, Lien terrestre, Séisme, Griffes
		Check("[ROUE] page : un totem pas appris est grisé avec son niveau, sans case ; les appris ont case et rond ; compte 3 / 3",
			rows[1].known == false and rows[1].level:IsShown() and not rows[1].box:IsShown()
			and rows[2].known and rows[2].box:IsShown() and rows[2].box.fill:IsShown() and earth.count:GetText() == "3 / 3"
			and rows[1].level:GetText() == "niv. 10")
		rows[3].box:GetScript("OnClick")(rows[3].box)
		local cfg = NS:ShamanWheelConfig()
		local unticked = not cfg.on.earth.earthbind and earth.count:GetText() == "2 / 3"
		rows[5].fav:GetScript("OnClick")(rows[5].fav)
		Check("[ROUE] page : la case retire de la roue, le rond choisit le favori ; la page et l'aperçu suivent",
			unticked and cfg.fav.earth == "stoneclaw" and block.preview.attrs and block.preview.attrs.sectors == 1,
			tostring(unticked) .. " " .. tostring(cfg.fav.earth) .. " " .. tostring(block.preview.attrs and block.preview.attrs.sectors)
			.. " " .. tostring(earth.count:GetText()))
		local fire = block.columns[2]
		known[3599] = true
		items[5176] = 0
		NS:ShamanWheelSettle(true)
		NS:ShamanWheelOptionsPaint()
		Check("[ROUE] page : objet-totem manquant nommé sous son élément", fire.note:GetText():find("10", 1, true) ~= nil)
	end
	-- la touche : déjà prise, il faut rappuyer ; Échap annule ; libre, posée
	local bound = {}
	_G.GetBindingAction = function(key) return key == "Z" and "MOVEFORWARD" or "" end
	_G.SetBinding = function(key, action) bound[key] = action; return true end
	_G.SaveBindings = function() end
	_G.GetBindingKey = function() return nil end
	_G.IsShiftKeyDown, _G.IsAltKeyDown, _G.IsControlKeyDown = function() return false end, function() return false end, function() return false end
	local state = {}
	local r1 = NS:ShamanWheelCaptureKey(state, "Z")
	local r2 = NS:ShamanWheelCaptureKey(state, "Z")
	local r3 = NS:ShamanWheelCaptureKey({}, "ESCAPE")
	local r4 = NS:ShamanWheelCaptureKey({}, "LSHIFT")
	local r5 = NS:ShamanWheelCaptureKey({}, "G")
	Check("[ROUE] touche : déjà prise, rappuyer remplace ; Échap annule ; un modificateur seul attend ; libre, posée",
		r1 == "taken" and r2 == true and bound.Z == NS.SHAMAN_WHEEL_BINDING and r3 == "cancel" and r4 == "wait"
		and r5 == true and bound.G == NS.SHAMAN_WHEEL_BINDING)
	inCombat = true
	local refused = NS:ShamanWheelCaptureKey({}, "H")
	inCombat = false
	Check("[ROUE] touche : jamais en combat", refused == false and bound.H == nil)
	NS.shamanWheelBlock = nil
end

for k, v in pairs(SAVED) do _G[k] = v end
NS.SHAMAN_TEST = nil
