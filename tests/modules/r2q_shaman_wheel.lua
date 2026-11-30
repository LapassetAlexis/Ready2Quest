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
	"GetTotemInfo", "GetTotemTimeLeft", "C_Secrets", "GetBindingKey", "SecureHandlerWrapScript" }) do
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
for _, file in ipairs({ "ShamanData.lua", "Shaman.lua", "ShamanWheel.lua", "ShamanWheelView.lua" }) do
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
	function o:GetAttribute(k) return self.attrs[k] end
	function o:GetWidth() return W end
	function o:GetHeight() return H end
	function o:GetMousePosition() return self.mx, self.my end
	return o
end
local function Button()
	local b = { attrs = {}, calls = {} }
	function b:SetAttribute(k, v) self.attrs[k] = v end
	function b:GetAttribute(k) return self.attrs[k] end
	function b:CallMethod(name, ...) self.calls[#self.calls + 1] = name end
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
	local sectors = NS:ShamanWheelContent()
	local earth, fire, air = sectors[1], sectors[2], sectors[3]
	Check("[ROUE] contenu : éléments connus seulement, trois par élément dans l'ordre d'utilité, favori = le premier, rang le plus haut",
		#sectors == 3 and earth.element == "earth" and #earth.totems == 3 and earth.totems[1].key == "strength"
		and earth.totems[2].key == "stoneskin" and earth.totems[2].spell == 8154 and earth.totems[3].key == "earthbind"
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
		owner.sectors == 3 and owner.dead == 30 and owner.inner == 86 and owner.count1 == 3 and owner.count2 == 1
		and owner.locked3 == true and button["type-fav1"] == "spell" and button["spell-fav1"] == "Totem 8075"
		and button["spell-s1_2"] == "Totem 8154" and button["spell-fav3"] == nil and button["type-s3_1"] == nil)
	local big = NS:ShamanWheelAttributes(sectors, 1.5)
	Check("[ROUE] taille : rayons à l'échelle", big.dead == 45 and big.inner == 129)
	local places = NS:ShamanWheelLayout(sectors, 1)
	local fav1, s12 = places[1], places[3]
	Check("[ROUE] places des icônes : favori au milieu de la couronne intérieure, parts au milieu de leur arc",
		#places == 3 + 3 + 1 + 1 and fav1.part == "fav1" and fav1.angle == 0 and fav1.radius == 58
		and s12.part == "s1_2" and s12.angle == 0 and s12.radius == 119)
	known = {}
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
	local w = NS:ShamanWheelBuild()
	_G.CreateFrame = savedCreate
	local button, owner = w and w.button, w and w.owner
	Check("[ROUE] un bouton sécurisé nommé (raccourci CLICK), appui et relâchement, action au relâchement ; l'extrait enveloppe son clic",
		button and button.template == "SecureActionButtonTemplate" and owner.template == "SecureHandlerBaseTemplate"
		and button.attrs.useOnKeyDown == false and button.clicks[1] == "AnyUp" and button.clicks[2] == "AnyDown"
		and wrapped and wrapped.frame == button and wrapped.script == "OnClick" and wrapped.header == owner
		and wrapped.pre == NS.SHAMAN_WHEEL_SNIPPET and NS.SHAMAN_WHEEL_BINDING == "CLICK Ready2QuestTotemWheel:LeftButton")
	known = { [8071] = true }
	items = { [5175] = 1 }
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

for k, v in pairs(SAVED) do _G[k] = v end
NS.SHAMAN_TEST = nil
