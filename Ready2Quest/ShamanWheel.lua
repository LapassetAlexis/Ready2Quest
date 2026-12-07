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
	SHAMAN_WHEEL_NOKEY   = "Roue des totems : choisis sa touche dans Ma classe (/r2q roue) ou dans Raccourcis, section Ready2Quest.",
	SHAMAN_WHEEL_POSED   = "déjà posé",
	SHAMAN_WHEEL_NEW     = "Nouveau totem : %s. L'ajouter à la roue : Ma classe › Roue des totems (/r2q roue).",
	SHAMAN_WHEEL_ADDED   = "Nouveau totem dans la roue : %s.",
	SHAMAN_WHEEL_LATER   = "Pas pendant un combat : la roue se règle après.",
	SHAMAN_WHEEL_RECALL  = "Rappel totémique",
	SHAMAN_WHEEL_CALL    = "Appel des éléments",
	SHAMAN_WHEEL_CANCEL  = "Annuler",
	SHAMAN_WHEEL_FAV_TITLE = "Favori",
	SHAMAN_WHEEL_CANCEL_HELP = "ou clic droit, ou Échap, à tout moment",
	SHAMAN_WHEEL_RECALL_HELP = "clic droit ou Échap : annuler",
	SHAMAN_WHEEL_CALL2   = "Appel des ancêtres",
	SHAMAN_WHEEL_CALL3   = "Appel des esprits",
	SHAMAN_WHEEL_CALL_SUB  = "pose %d totems · 3 s sans bouger",
	SHAMAN_WHEEL_CALL_SUB1 = "pose 1 totem · 3 s sans bouger",
	SHAMAN_WHEEL_CALL_SUB0 = "3 s sans bouger",
	SHAMAN_WHEEL_RECALL_SUB = "rend un quart du mana des totems posés",
	SHAMAN_WHEEL_QUICK_HINT = "Appel des éléments et Rappel totémique : tu peux les mettre dans la couronne du milieu de la roue (Ma classe › Roue des totems, /r2q roue).",
	SHAMAN_FX_strength   = "augmente la Force du groupe",
	SHAMAN_FX_stoneskin  = "réduit les dégâts de mêlée subis",
	SHAMAN_FX_earthbind  = "ralentit les ennemis autour",
	SHAMAN_FX_tremor     = "retire peur, charme et sommeil",
	SHAMAN_FX_stoneclaw  = "attire les coups des ennemis",
	SHAMAN_FX_searing    = "frappe ta cible de feu",
	SHAMAN_FX_magma      = "brûle les ennemis autour",
	SHAMAN_FX_flametongue = "arme du groupe : dégâts de feu",
	SHAMAN_FX_frostres   = "résistance au Givre du groupe",
	SHAMAN_FX_manaspring = "rend du mana au groupe",
	SHAMAN_FX_healing    = "soigne le groupe peu à peu",
	SHAMAN_FX_poison     = "retire un poison toutes les 5 s",
	SHAMAN_FX_manatide   = "rend beaucoup de mana, peu de temps",
	SHAMAN_FX_disease    = "retire une maladie toutes les 5 s",
	SHAMAN_FX_fireres    = "résistance au Feu du groupe",
	SHAMAN_FX_windfury   = "arme du groupe : coups en plus",
	SHAMAN_FX_graceair   = "augmente l'Agilité du groupe",
	SHAMAN_FX_grounding  = "attire un sort ennemi",
	SHAMAN_FX_natureres  = "résistance à la Nature du groupe",
	SHAMAN_FX_windwall   = "réduit les dégâts à distance",
	SHAMAN_FX_sentry     = "montre les alentours",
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
	SHAMAN_WHEEL_NOKEY   = "Totem wheel: pick its key in My class (/r2q roue) or in Key Bindings, Ready2Quest section.",
	SHAMAN_WHEEL_POSED   = "already placed",
	SHAMAN_WHEEL_NEW     = "New totem: %s. Add it to the wheel: My class › Totem wheel (/r2q roue).",
	SHAMAN_WHEEL_ADDED   = "New totem in the wheel: %s.",
	SHAMAN_WHEEL_LATER   = "Not in combat: the wheel is set up afterwards.",
	SHAMAN_WHEEL_RECALL  = "Totemic Recall",
	SHAMAN_WHEEL_CALL    = "Call of the Elements",
	SHAMAN_WHEEL_CANCEL  = "Cancel",
	SHAMAN_WHEEL_FAV_TITLE = "Favourite",
	SHAMAN_WHEEL_CANCEL_HELP = "or right-click, or Escape, at any time",
	SHAMAN_WHEEL_RECALL_HELP = "right-click or Escape: cancel",
	SHAMAN_WHEEL_CALL2   = "Call of the Ancestors",
	SHAMAN_WHEEL_CALL3   = "Call of the Spirits",
	SHAMAN_WHEEL_CALL_SUB  = "places %d totems · 3 s, standing still",
	SHAMAN_WHEEL_CALL_SUB1 = "places 1 totem · 3 s, standing still",
	SHAMAN_WHEEL_CALL_SUB0 = "3 s, standing still",
	SHAMAN_WHEEL_RECALL_SUB = "returns a quarter of the mana of placed totems",
	SHAMAN_WHEEL_QUICK_HINT = "Call of the Elements and Totemic Recall: you can put them in the middle ring of the wheel (My class › Totem wheel, /r2q roue).",
	SHAMAN_FX_strength   = "raises the group's Strength",
	SHAMAN_FX_stoneskin  = "reduces melee damage taken",
	SHAMAN_FX_earthbind  = "slows enemies around it",
	SHAMAN_FX_tremor     = "removes fear, charm and sleep",
	SHAMAN_FX_stoneclaw  = "draws enemy attacks",
	SHAMAN_FX_searing    = "hits your target with fire",
	SHAMAN_FX_magma      = "burns enemies around it",
	SHAMAN_FX_flametongue = "group weapons: fire damage",
	SHAMAN_FX_frostres   = "group Frost resistance",
	SHAMAN_FX_manaspring = "restores mana to the group",
	SHAMAN_FX_healing    = "heals the group over time",
	SHAMAN_FX_poison     = "removes a poison every 5 s",
	SHAMAN_FX_manatide   = "lots of mana, for a short time",
	SHAMAN_FX_disease    = "removes a disease every 5 s",
	SHAMAN_FX_fireres    = "group Fire resistance",
	SHAMAN_FX_windfury   = "group weapons: extra attacks",
	SHAMAN_FX_graceair   = "raises the group's Agility",
	SHAMAN_FX_grounding  = "draws an enemy spell",
	SHAMAN_FX_natureres  = "group Nature resistance",
	SHAMAN_FX_windwall   = "reduces ranged damage taken",
	SHAMAN_FX_sentry     = "shows the surroundings",
}
ns.RegisterStrings(FR, EN)
-- réglages du compte ; le contenu de la roue est par personnage (Ready2QuestCharDB)
ns.RegisterDefaults({ shamanWheel = true, shamanWheelAtCursor = true, shamanWheelScale = 100,
	shamanWheelCenter = "none", shamanWheelAutoAdd = true, shamanWheelFar = 100 })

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
-- haut), sx, sy (du point d'appui au curseur, ou nil) et `owner` (ses
-- attributs : sectors, dead, inner, count<q>, locked<q>, center, still,
-- far). Sortie : `result`, le nom de la part (« fav<q> », « s<q>_<n> »,
-- « recall » : le sort du centre) ou false. Dans l'ordre : le centre (rien,
-- ou son sort : Rappel totémique, Appel des éléments ; un appui-relâche sur
-- place le lance : le code sécurisé ne voit que le départ et l'arrivée du
-- curseur, pas le chemin) ; pas bougé de `still` points depuis l'appui : rien ;
-- au-delà de `far` du centre (réglage) : rien ; sinon la part visée. Pas de fonction ni de table : l'environnement restreint du client
-- les refuse. Angle 0 = haut, sens des aiguilles d'une montre.
-- 2.2.0 bêta 8 : en mode raccourcis (attribut `quick`), la couronne du milieu
-- ne suit plus les éléments : quatre quarts fixes, « quick1 » en haut,
-- « quick2 » à droite, « quick3 » en bas, « quick4 » à gauche (attributs
-- quick<i> : la place lance quelque chose) ; une place vide ne lance rien.
ns.SHAMAN_WHEEL_GEOMETRY = [[
local result = false
local sectors = owner:GetAttribute("sectors") or 0
local dist = math.sqrt(dx * dx + dy * dy)
local still = owner:GetAttribute("still") or 0
local far = owner:GetAttribute("far") or 0
if sectors > 0 and dist < (owner:GetAttribute("dead") or 0) then
	result = owner:GetAttribute("center") or false
elseif sectors > 0 and sx and (sx * sx + sy * sy) < still * still then
	result = false
elseif sectors > 0 and far > 0 and dist > far then
	result = false
elseif sectors > 0 then
	local angle = (math.deg(math.atan2(dx, dy)) + 360) % 360
	if owner:GetAttribute("quick") and dist < (owner:GetAttribute("inner") or 0) then
		local i = math.floor(((angle + 45) % 360) / 90) + 1
		if i > 4 then i = 4 end
		if owner:GetAttribute("quick" .. i) then result = "quick" .. i end
	else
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
-- 2.2.0 bêta 6 : Échap pendant l'ouverture (liaison en surcharge qui clique
-- ce bouton sous le nom « cancel ») : annulé
if button == "cancel" then
	if down and self:GetAttribute("ox") then
		self:SetAttribute("cancelled", true)
		local catcher = owner:GetFrameRef("cancel")
		if catcher then catcher:Hide() end
		self:CallMethod("WheelCancelled", "key")
	elseif not down then
		self:ClearBindings()
	end
	return false
end
if down then
	local x, y = owner:GetMousePosition()
	if not x then return false end
	if (owner:GetAttribute("sectors") or 0) == 0 then
		self:CallMethod("WheelEmpty")
		return false
	end
	local px, py = x, y
]] .. ns.SHAMAN_WHEEL_CENTER .. [[
	self:SetAttribute("ox", x)
	self:SetAttribute("oy", y)
	self:SetAttribute("px", px)
	self:SetAttribute("py", py)
	self:SetAttribute("cancelled", nil)
	self:SetBindingClick(true, "ESCAPE", self, "cancel")
	local catcher = owner:GetFrameRef("cancel")
	if catcher then catcher:Show() end
	self:CallMethod("WheelOpen", x, y, px, py)
	return false
end
self:ClearBindings()
local catcher = owner:GetFrameRef("cancel")
if catcher then catcher:Hide() end
self:CallMethod("WheelClose")
local ox, oy = self:GetAttribute("ox"), self:GetAttribute("oy")
local px, py = self:GetAttribute("px"), self:GetAttribute("py")
local cancelled = self:GetAttribute("cancelled")
self:SetAttribute("ox", nil)
self:SetAttribute("oy", nil)
self:SetAttribute("px", nil)
self:SetAttribute("py", nil)
self:SetAttribute("cancelled", nil)
if cancelled then return false end
local mx, my = owner:GetMousePosition()
if not (mx and ox) then return false end
local dx, dy = (mx - ox) * owner:GetWidth(), (my - oy) * owner:GetHeight()
local sx, sy
if px then sx, sy = (mx - px) * owner:GetWidth(), (my - py) * owner:GetHeight() end
]] .. ns.SHAMAN_WHEEL_GEOMETRY .. [[
return result
]]

-- La géométrie en Lua ordinaire, pour l'affichage et les tests :
-- pick(dx, dy, owner, sx, sy) -> part ou false ; center(x, y, owner) -> x, y
local load5 = rawget(_G, "loadstring") or load
ns.ShamanWheelPick = load5("local dx, dy, owner, sx, sy = ...\n" .. ns.SHAMAN_WHEEL_GEOMETRY .. "\nreturn result", "wheel-geometry")
ns.ShamanWheelCenter = load5("local x, y, owner = ...\n" .. ns.SHAMAN_WHEEL_CENTER .. "\nreturn x, y", "wheel-center")

-- ---------------------------------------------------------------------------
-- Le contenu : par élément, les totems de la roue (hors combat)
-- ---------------------------------------------------------------------------
-- Le contenu choisi, par personnage : { on = { <élément> = { <clé> = true } },
-- fav = { <élément> = <clé> }, seen = { <clé> = true } }. Un élément jamais
-- réglé reçoit le contenu par défaut : trois totems connus dans l'ordre
-- d'utilité, le premier favori.
function ns:ShamanWheelConfig()
	local db = rawget(_G, "Ready2QuestCharDB")
	if type(db) ~= "table" then
		db = {}
		_G.Ready2QuestCharDB = db
	end
	db.wheel = type(db.wheel) == "table" and db.wheel or {}
	local cfg = db.wheel
	cfg.on, cfg.fav, cfg.seen = cfg.on or {}, cfg.fav or {}, cfg.seen or {}
	return cfg
end

-- Les totems connus d'un élément, dans l'ordre d'utilité : { totem, rank }
function ns:ShamanKnownTotems(element)
	local list = {}
	for _, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
		local rank = self:ShamanHighestRank(totem)
		if rank then list[#list + 1] = { totem = totem, rank = rank } end
	end
	return list
end

-- Range les totems appris depuis la dernière fois : 2.2.0 bêta 4 (demande
-- du joueur), tout totem appris entre dans la roue, sans plafond par élément
-- (réglage « Ajouter seul les nouveaux totems », actif par défaut ; coupé :
-- une ligne le propose). Les totems déjà vus mais laissés dehors par l'ancien
-- plafond de trois (bêtas 1 à 3) entrent une fois (cfg.v = 2).
-- Rend la liste des messages à dire (pour les tests).
function ns:ShamanWheelSettle(quiet)
	local cfg = self:ShamanWheelConfig()
	local auto = self:DB().shamanWheelAutoAdd ~= false
	local said = {}
	-- bêtas 1 à 3 : trois par élément au plus ; les autres totems déjà vus
	-- entrent maintenant, une fois
	local migrate = (cfg.v or 1) < 2
	cfg.v = 2
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local known = self:ShamanKnownTotems(element)
		local fresh = cfg.on[element] == nil
		if fresh and #known > 0 then cfg.on[element] = {} end
		local on = cfg.on[element]
		for _, entry in ipairs(known) do
			local key = entry.totem.key
			local name = self:ShamanSpellName(entry.rank) or key
			if not cfg.seen[key] then
				cfg.seen[key] = true
				if fresh or auto then
					on[key] = true
					if not fresh then said[#said + 1] = self:F("SHAMAN_WHEEL_ADDED", name) end
				else
					said[#said + 1] = self:F("SHAMAN_WHEEL_NEW", name)
				end
			elseif migrate and on and auto and not on[key] then
				on[key] = true
			end
		end
		if on and (not cfg.fav[element] or not on[cfg.fav[element]]) then
			cfg.fav[element] = nil
			for _, entry in ipairs(known) do
				if on[entry.totem.key] then cfg.fav[element] = entry.totem.key; break end
			end
		end
	end
	if not quiet then for _, line in ipairs(said) do self:Print(line) end end
	return said
end

-- Rend la liste des secteurs : { element, locked, totems = { { key, spell, name, icon } }, fav }
function ns:ShamanWheelContent()
	local cfg = self:ShamanWheelConfig()
	local sectors = {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local list, fav = {}, nil
		local on = cfg.on[element] or {}
		for _, entry in ipairs(self:ShamanKnownTotems(element)) do
			local key = entry.totem.key
			if on[key] then
				local item = { key = key, spell = entry.rank, name = self:ShamanSpellName(entry.rank),
					icon = self:ShamanSpellIcon(entry.rank), element = element }
				list[#list + 1] = item
				if cfg.fav[element] == key then fav = item end
			end
		end
		if #list > 0 then
			-- objet-totem illisible : on ne verrouille pas (« je ne sais pas »)
			local locked = self:ShamanHasTotemItem(element) == false
			sectors[#sectors + 1] = { element = element, locked = locked, totems = list, fav = fav or list[1] }
		end
	end
	return sectors
end

-- 2.2.0 bêta 8 : les raccourcis de la couronne du milieu, par personnage.
-- cfg.inner = "quick" (sinon : un favori par élément, comme avant) et
-- cfg.quick = { haut, droite, bas, gauche }, chaque place valant "none",
-- "call1" à "call3" (un Appel), "recall" (le Rappel totémique) ou
-- "fav:<élément>" (le favori de cet élément). Rien ne change tout seul : une
-- place dont le sort n'est pas appris, ou dont l'élément n'a pas de totem
-- dans la roue, reste vide. Rend nil en mode favoris, sinon quatre places
-- { value, kind, spell, page, name, icon, element, totem, locked, usable }.
function ns:ShamanWheelQuick(sectors)
	local cfg = self:ShamanWheelConfig()
	if cfg.inner ~= "quick" then return nil end
	local slots = {}
	for i = 1, 4 do
		local value = type(cfg.quick) == "table" and cfg.quick[i] or "none"
		local slot = { value = value }
		local call = ns.SHAMAN_CALLS[value]
		local spec = call or (value == "recall" and ns.SHAMAN_RECALL) or nil
		if spec then
			slot.kind, slot.spell, slot.page = call and "call" or "recall", spec.spell, call and call.page or nil
			-- pas encore appris : la place garde son icône, estompée, et ne lance rien
			slot.name, slot.icon = self:ShamanSpellName(spec.spell), self:ShamanSpellIcon(spec.spell)
			slot.usable = self:ShamanKnows(spec.spell) and slot.name ~= nil
		elseif type(value) == "string" and value:sub(1, 4) == "fav:" then
			for _, sector in ipairs(sectors or {}) do
				if sector.element == value:sub(5) and sector.fav then
					slot.kind, slot.element, slot.totem, slot.locked = "fav", sector.element, sector.fav, sector.locked and true or false
					slot.name, slot.icon = sector.fav.name or sector.fav.spell, sector.fav.icon
					slot.usable = not sector.locked and slot.name ~= nil
				end
			end
		end
		slots[i] = slot
	end
	return slots
end

-- Une fois par personnage : l'Appel des éléments ou le Rappel totémique est
-- appris et la couronne du milieu est encore aux favoris : la page le propose
function ns:ShamanWheelQuickHint()
	local cfg = self:ShamanWheelConfig()
	if cfg.quickHint or cfg.inner == "quick" then return false end
	if not (self:ShamanKnows(ns.SHAMAN_CALLS.call1.spell) or self:ShamanKnows(ns.SHAMAN_RECALL.spell)) then return false end
	cfg.quickHint = true
	self:Print(L.SHAMAN_WHEEL_QUICK_HINT)
	return true
end

-- Les attributs du cadre plein écran (lus par la géométrie) et du bouton
-- (le sort de chaque part), à partir du contenu. `apply(frame, key, value)`.
-- Rend aussi les raccourcis (nil en mode favoris).
function ns:ShamanWheelAttributes(sectors, scale)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	local db = self:DB()
	-- le sort du centre (part « recall » de l'extrait), s'il est appris
	local spec = ns.SHAMAN_CENTER_SPELLS[db.shamanWheelCenter or "none"]
	local recall = spec and self:ShamanKnows(spec.spell) and self:ShamanSpellName(spec.spell) or nil
	local owner = { sectors = #sectors, dead = w.dead * scale, inner = w.inner * scale,
		reach = ((self.ShamanWheelRadii and select(2, self:ShamanWheelRadii(sectors)) or w.outer)
			+ (ns.SHAMAN_WHEEL_RIM or 0) + w.margin) * scale, atcursor = db.shamanWheelAtCursor ~= false,
		center = recall and "recall" or nil,
		-- bêta 6 : pas bougé de 8 points depuis l'appui : rien ; trop loin du
		-- bord (réglage, en points au-delà du bord dessiné ; 0 : jamais) : rien
		still = 8 * scale, far = nil }
	local farBeyond = tonumber(db.shamanWheelFar) or 0
	if farBeyond > 0 then
		local rOuter = self.ShamanWheelRadii and select(2, self:ShamanWheelRadii(sectors)) or w.outer
		owner.far = (rOuter + (ns.SHAMAN_WHEEL_RIM or 0) + farBeyond) * scale
	end
	local button = { ["type-recall"] = recall and "spell" or nil, ["spell-recall"] = recall }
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
	-- bêta 8 : les raccourcis (quatre quarts fixes de la couronne du milieu)
	local quick = self:ShamanWheelQuick(sectors)
	owner.quick = quick and true or nil
	for i = 1, 4 do
		local slot = quick and quick[i]
		local on = slot and slot.usable and true or nil
		owner["quick" .. i] = on
		button["type-quick" .. i] = on and "spell" or nil
		button["spell-quick" .. i] = on and slot.name or nil
	end
	return owner, button, quick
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
	-- 2.2.0 bêta 6 : le clic droit annule. Un cadre plein écran, montré par
	-- l'extrait pendant l'ouverture, ne prend que le bouton droit (les autres
	-- traversent : la roue peut être liée à un bouton latéral de la souris)
	local setRef = rawget(_G, "SecureHandlerSetFrameRef")
	local okCatcher, catcher = pcall(CreateFrame, "Button", BUTTON_NAME .. "Cancel", UIParent, "SecureHandlerClickTemplate")
	if okCatcher and catcher and type(setRef) == "function" then
		catcher:SetAllPoints(UIParent)
		catcher:SetFrameStrata("FULLSCREEN_DIALOG")
		catcher:RegisterForClicks("RightButtonDown")
		if catcher.SetPassThroughButtons then
			pcall(catcher.SetPassThroughButtons, catcher, "LeftButton", "MiddleButton", "Button4", "Button5")
		end
		catcher:Hide()
		setRef(catcher, "wheel", button)
		setRef(owner, "cancel", catcher)
		catcher:SetAttribute("_onclick", [[
			self:Hide()
			local wheel = self:GetFrameRef("wheel")
			if wheel and wheel:GetAttribute("ox") then
				wheel:SetAttribute("cancelled", true)
				wheel:CallMethod("WheelCancelled", "mouse")
			end
		]])
		wheel.catcher = catcher
	end
	-- l'affichage, hors code sécurisé
	button.WheelOpen = function(_, x, y, px, py) ns:ShamanWheelOpen(x, y, px, py) end
	button.WheelCancelled = function() ns:ShamanWheelClose(true) end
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

-- Hors combat, roue fermée : plus de surcharge d'Échap ni de cadre du clic
-- droit (un relâchement perdu, une bascule de fenêtre touche tenue)
function ns:ShamanWheelCleanup()
	if not wheel.button or InCombat() or wheel.button:GetAttribute("ox") then return false end
	local clear = rawget(_G, "ClearOverrideBindings")
	if type(clear) == "function" then pcall(clear, wheel.button) end
	if wheel.catcher then wheel.catcher:Hide() end
	return true
end

-- Pose le contenu (hors combat ; en combat : à la fin du combat)
function ns:ShamanWheelRefresh()
	if not wheel.button then return false end
	if InCombat() then
		wheel.pending = true
		return false
	end
	wheel.pending = nil
	local db = self:DB()
	db.shamanWheelSweep = nil   -- diagnostic de la bêta 4, sans objet
	local on = db.shamanWheel ~= false
	if on then self:ShamanWheelSettle() end
	local sectors = on and self:ShamanWheelContent() or {}
	wheel.scale = math.max(0.7, math.min(1.5, (tonumber(db.shamanWheelScale) or 100) / 100))
	local ownerAttrs, buttonAttrs, quick = self:ShamanWheelAttributes(sectors, wheel.scale)
	for key, value in pairs(ownerAttrs) do wheel.owner:SetAttribute(key, value) end
	for q = 1, 4 do
		if ownerAttrs["count" .. q] == nil then wheel.owner:SetAttribute("count" .. q, nil) end
		if ownerAttrs["locked" .. q] == nil then wheel.owner:SetAttribute("locked" .. q, nil) end
	end
	if ownerAttrs.center == nil then wheel.owner:SetAttribute("center", nil) end
	if ownerAttrs.far == nil then wheel.owner:SetAttribute("far", nil) end
	wheel.owner:SetAttribute("quick", ownerAttrs.quick)
	for i = 1, 4 do
		wheel.owner:SetAttribute("quick" .. i, ownerAttrs["quick" .. i])
		wheel.button:SetAttribute("type-quick" .. i, buttonAttrs["type-quick" .. i])
		wheel.button:SetAttribute("spell-quick" .. i, buttonAttrs["spell-quick" .. i])
	end
	wheel.button:SetAttribute("type-recall", buttonAttrs["type-recall"])
	wheel.button:SetAttribute("spell-recall", buttonAttrs["spell-recall"])
	for q = 1, 4 do
		wheel.button:SetAttribute("type-fav" .. q, buttonAttrs["type-fav" .. q])
		wheel.button:SetAttribute("spell-fav" .. q, buttonAttrs["spell-fav" .. q])
		for n = 1, 8 do
			wheel.button:SetAttribute("type-s" .. q .. "_" .. n, buttonAttrs["type-s" .. q .. "_" .. n])
			wheel.button:SetAttribute("spell-s" .. q .. "_" .. n, buttonAttrs["spell-s" .. q .. "_" .. n])
		end
	end
	wheel.sectors, wheel.attrs, wheel.quick = sectors, ownerAttrs, quick
	if on and #sectors > 0 then self:ShamanWheelQuickHint() end
	return true
end

-- Les totems qu'un Appel posera : ceux de sa page dans la barre de totems du
-- jeu, en icônes, dans l'ordre Terre, Feu, Eau, Air. L'action d'un
-- emplacement : (barre - 1) × 12 + (page - 1) × 4 + emplacement (Feu 1,
-- Terre 2, Eau 3, Air 4 : MultiCastActionBarFrame.lua du client). Lu hors
-- combat ; en combat, ou si le client ne répond pas, la dernière lecture.
function ns:ShamanCallSet(page)
	wheel.sets = wheel.sets or {}
	local last = wheel.sets[page] or {}
	if InCombat() then return last end
	local bar = rawget(_G, "C_ActionBar")
	local index = type(bar) == "table" and bar.GetMultiCastBarIndex or nil
	local texture = type(bar) == "table" and bar.GetActionTexture or rawget(_G, "GetActionTexture")
	if type(index) ~= "function" or type(texture) ~= "function" then return last end
	local ok, barIndex = pcall(index)
	if not ok then return last end
	barIndex = Plain(barIndex)
	if type(barIndex) ~= "number" then return last end
	local list = {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local okIcon, icon = pcall(texture, (barIndex - 1) * 12 + (page - 1) * 4 + ns.SHAMAN_TOTEM_SLOTS[element])
		if okIcon then
			icon = Plain(icon)
			if icon ~= nil then list[#list + 1] = icon end
		end
	end
	wheel.sets[page] = list
	return list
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
	local quick = {}
	for i, slot in ipairs(wheel.quick or {}) do quick[i] = tostring(slot.value) .. (slot.usable and "" or "(off)") end
	line(self, "wheel middle ring: " .. (#quick > 0 and table.concat(quick, " ") or "favourites"))
end

-- Le totem posé de chaque élément : hors combat, lu (GetTotemInfo) ; en
-- combat (le jeu le cache), déduit des lancers du joueur et de la durée du
-- totem. Rend la clé du totem, ou nil.
local BY_SPELL
local function SpellIndex()
	if BY_SPELL then return BY_SPELL end
	BY_SPELL = {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do
		for _, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
			for _, id in ipairs(totem.ranks) do BY_SPELL[id] = { element = element, totem = totem } end
		end
	end
	return BY_SPELL
end

function ns:ShamanTotemCast(unit, _, spellID)
	if Plain(unit) ~= "player" then return false end
	local hit = SpellIndex()[Plain(spellID)]
	if not hit then return false end
	local now = Plain((pcall(GetTime) and GetTime()) or nil)
	wheel.placed = wheel.placed or {}
	wheel.placed[hit.element] = { key = hit.totem.key, at = now, duration = hit.totem.duration }
	return true
end

function ns:ShamanPlaced(element)
	local slot = ns.SHAMAN_TOTEM_SLOTS[element]
	local info = rawget(_G, "GetTotemInfo")
	if slot and type(info) == "function" and not InCombat() then
		local ok, have, name = pcall(info, slot)
		have, name = Plain(have), Plain(name)
		if ok and have == false then
			if wheel.placed then wheel.placed[element] = nil end
			return nil
		end
		if ok and have == true and type(name) == "string" then
			for _, entry in ipairs(self:ShamanKnownTotems(element)) do
				local spell = self:ShamanSpellName(entry.rank)
				if spell and name:sub(1, #spell) == spell then return entry.totem.key end
			end
		end
	end
	local mark = wheel.placed and wheel.placed[element]
	if not mark then return nil end
	local now = Plain((pcall(GetTime) and GetTime()) or nil)
	if type(now) == "number" and type(mark.at) == "number" and now - mark.at > mark.duration then
		wheel.placed[element] = nil
		return nil
	end
	return mark.key
end

-- /r2q roue : la page de réglage
ns.EXTRA_COMMANDS = ns.EXTRA_COMMANDS or {}
ns.EXTRA_COMMANDS.roue = function(self)
	if self.SelectOptionsPage then
		if self.ToggleOptions and not (self.optionsFrame and self.optionsFrame:IsShown()) then self:ToggleOptions() end
		self:SelectOptionsPage("classe")
	end
end
ns.EXTRA_COMMANDS.wheel = ns.EXTRA_COMMANDS.roue

-- Les événements : contenu à jour hors combat
if ns.On and not ns.SHAMAN_TEST then
	local function Refresh() ns:ShamanWheelRefresh() end
	ns.On("PLAYER_ENTERING_WORLD", "shaman", function()
		ns:ShamanWheelBuild()
		Refresh()
		ns:ShamanWheelCleanup()
		local key = BoundKey()
		if not key and not wheel.saidKey and (wheel.sectors and #wheel.sectors > 0) then
			wheel.saidKey = true
			ns:Print(L.SHAMAN_WHEEL_NOKEY)
		end
	end, "shaman:wheel")
	ns.On("SPELLS_CHANGED", "shaman", Refresh, "shaman:wheel")
	ns.On("BAG_UPDATE_DELAYED", "shaman", Refresh, "shaman:wheel")
	ns.On("PLAYER_REGEN_ENABLED", "shaman", function()
		if wheel.pending then Refresh() end
		ns:ShamanWheelCleanup()
	end, "shaman:wheel")
	ns.On("UNIT_SPELLCAST_SUCCEEDED", "shaman", function(...) ns:ShamanTotemCast(...) end, "shaman:wheel")
end

if ns.Mark then ns.Mark("ShamanWheel") end
