-- ShamanWheelView.lua -- Ready2Quest 2.2.0 : le dessin de la roue des totems
--
-- Hors code sécurisé : l'extrait du bouton (ShamanWheel.lua) appelle
-- WheelOpen à l'appui et WheelClose au relâchement ; entre les deux, la part
-- sous le curseur s'éclaire, calculée par le même texte de géométrie que
-- l'extrait (ns.ShamanWheelPick). Le dessin ne décide rien : c'est le bouton
-- qui lance.
--
-- Un « canevas » sert deux fois : la roue en jeu (sous le curseur) et
-- l'aperçu de la page Ma classe › Roue des totems (survolé à la souris).
--
-- 2.2.0 bêta 4 (spec du fil de recherche, docs/r2q-chamane : « sélection
-- revue ») : l'anneau doré du jeu au bord, réduit à un filet de 5 points par
-- notre disque sombre posé dessus ; un filet d'or entre les deux couronnes,
-- la couronne du milieu un ton plus claire ; la case visée, et elle seule,
-- éclairée par un balayage de recharge figé (cadre Cooldown en pause, texture
-- en anneau à nous : une part exacte à tout angle, sans débordement), deux
-- traits sur ses côtés, l'icône visée grossie ; favori visé = secteur du
-- milieu, totem visé = sa case au bord. Plusieurs totems par élément : la
-- couronne du bord grandit dans le dessin seulement. Sans atlas ou sans
-- Cooldown : le dessin au trait de la bêta 2.
--
-- 2.2.0 bêta 8 : en mode raccourcis, la couronne du milieu montre quatre
-- places fixes (haut, droite, bas, gauche) : un Appel (avec, en petit, les
-- totems que sa page de la barre de totems du jeu posera), le Rappel
-- totémique, ou le favori d'un élément ; une place vide ne montre rien.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end
local L = ns.L
local Theme = ns.Theme

local ELEMENT_LABEL = { earth = "ELEMENT_EARTH", fire = "ELEMENT_FIRE", water = "ELEMENT_WATER", air = "ELEMENT_AIR" }
local TEXTURES = "Interface\\AddOns\\Ready2Quest\\Textures\\"

-- Les images de roue du client Forever (UiTextureAtlasMember, build
-- 1.60.1.70753), par leur nom : rien d'embarqué
ns.SHAMAN_WHEEL_ART = {
	bg      = "radial_wheel_bg",               -- ombre portée de la roue
	ring    = "specdial_outer_titanlinering",  -- bord doré (et filet entre les couronnes)
	hub     = "specdial_center_innerring",     -- anneau fin du centre
	close   = "radial_wheel_select_close",     -- centre visé
	closeIcon = "radial_wheel_icon_close",     -- la croix du centre
	pointer = "radial_wheel_select_pointer",   -- la flèche, du centre vers la part visée
}
-- l'épaisseur d'or visible au bord (choix du joueur, 2026-12-01 : 5 points)
ns.SHAMAN_WHEEL_RIM = 5

-- montrer / cacher (sans SetShown, absent de certaines régions simulées)
local function Shown(region, on)
	if on then region:Show() else region:Hide() end
end

local function Color(token, alpha)
	local c = token or Theme.TEXT
	return c[1], c[2], c[3], alpha or 1
end

local function Polar(radius, angle)
	local rad = math.rad(angle)
	return radius * math.sin(rad), radius * math.cos(rad)
end

-- ---------------------------------------------------------------------------
-- Les rayons et les places
-- ---------------------------------------------------------------------------
-- La couronne du bord suit la case la plus étroite (cinq ou six totems par
-- élément) : rayon des icônes et rayon dessiné, à l'échelle 100 %. Le choix de
-- la part, au-delà de `inner`, ne lit que l'angle : rien ne change pour le geste.
function ns:ShamanWheelRadii(sectors)
	local w = ns.SHAMAN_WHEEL
	local count = #sectors
	local narrow = 360
	for _, sector in ipairs(sectors) do
		narrow = math.min(narrow, (360 / math.max(1, count)) / math.max(1, #sector.totems))
	end
	local rIcon = (w.inner + w.outer) / 2
	if narrow < 180 then
		rIcon = math.max(rIcon, (w.icon + 4) / 2 / math.sin(math.rad(narrow / 2)))
	end
	local rOut = math.min(190, math.max(w.outer, math.ceil(rIcon + w.icon / 2 + 16)))
	return rIcon, rOut
end

-- Les places des icônes : favori au milieu de la couronne intérieure, chaque
-- totem au milieu de sa part dans la couronne extérieure. Angle 0 = haut,
-- sens des aiguilles. Rend { { part, element, totem, angle, radius, fav, a1, a2, r1, r2 } }.
-- `quick` (bêta 8, les quatre places de ns:ShamanWheelQuick) : la couronne
-- du milieu ne porte plus les favoris des secteurs mais ces places, par
-- quarts fixes ; chacune garde sa place d'origine dans `quick` (une place
-- « favori » se dessine et se nomme comme un favori).
function ns:ShamanWheelLayout(sectors, scale, quick)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	local places = {}
	local count = #sectors
	if count == 0 then return places end
	local rIcon, rOuter = self:ShamanWheelRadii(sectors)
	local span = 360 / count
	local rFav = (w.dead + w.inner) / 2 * scale
	for q, sector in ipairs(sectors) do
		local center = (q - 1) * span
		if not quick then
			places[#places + 1] = { part = "fav" .. q, element = sector.element, totem = sector.fav, angle = center,
				radius = rFav, fav = true, locked = sector.locked,
				a1 = center - span / 2, a2 = center + span / 2, r1 = w.dead * scale, r2 = w.inner * scale }
		end
		local k = #sector.totems
		for n, totem in ipairs(sector.totems) do
			local angle, width
			if count == 1 then
				angle, width = (n - 1) * 360 / k, 360 / k
			else
				angle, width = center - span / 2 + (n - 0.5) * span / k, span / k
			end
			places[#places + 1] = { part = "s" .. q .. "_" .. n, element = sector.element, totem = totem,
				angle = angle % 360, radius = rIcon * scale, locked = sector.locked,
				a1 = angle - width / 2, a2 = angle + width / 2, r1 = w.inner * scale, r2 = rOuter * scale }
		end
	end
	for i = 1, quick and 4 or 0 do
		local slot = quick[i]
		if slot and slot.kind then
			local center = (i - 1) * 90
			places[#places + 1] = { part = "quick" .. i, quick = slot, element = slot.element, totem = slot.totem,
				fav = slot.kind == "fav" or nil, locked = not slot.usable, angle = center,
				radius = (slot.kind == "call" and w.callAt or (w.dead + w.inner) / 2) * scale,
				a1 = center - 45, a2 = center + 45, r1 = w.dead * scale, r2 = w.inner * scale }
		end
	end
	return places
end

-- un faux « owner » qui lit les attributs posés (pour la géométrie hors code sécurisé)
local function AttrReader(attrs)
	return { GetAttribute = function(_, key) return attrs and attrs[key] end }
end
ns.ShamanWheelAttrReader = AttrReader

-- Le texte de la plaque : nom, puis (favori en tête) élément, effet, déjà
-- posé, objet-totem manquant
function ns:ShamanWheelPlateText(place)
	if not place then return nil end
	local slot = place.quick
	if slot and slot.kind ~= "fav" then
		-- bêta 8 : un raccourci qui n'est pas un totem (un Appel, le Rappel)
		if slot.kind == "recall" then return slot.name or L.SHAMAN_WHEEL_RECALL, L.SHAMAN_WHEEL_RECALL_SUB end
		local count = place.count or 0
		local sub = L.SHAMAN_WHEEL_CALL_SUB0
		if count == 1 then sub = L.SHAMAN_WHEEL_CALL_SUB1 elseif count > 1 then sub = self:F("SHAMAN_WHEEL_CALL_SUB", count) end
		return slot.name or L.SHAMAN_WHEEL_CALL, sub
	end
	local parts = {}
	if place.fav then parts[#parts + 1] = L.SHAMAN_WHEEL_FAV_TITLE end
	parts[#parts + 1] = L[ELEMENT_LABEL[place.element]]
	local fx = place.totem and place.totem.key and L["SHAMAN_FX_" .. place.totem.key]
	if fx and fx ~= "SHAMAN_FX_" .. place.totem.key then parts[#parts + 1] = fx end
	if place.posed then parts[#parts + 1] = L.SHAMAN_WHEEL_POSED end
	if place.locked then parts[#parts + 1] = L.SHAMAN_WHEEL_NOITEM end
	return (place.totem and place.totem.name) or "?", table.concat(parts, " · ")
end

-- ---------------------------------------------------------------------------
-- Le canevas
-- ---------------------------------------------------------------------------
-- Un pinceau : un cadre Cooldown en pause dont le balayage découpe une part
-- exacte de sa texture (la technique des cadrans du jeu :
-- CooldownFrame_SetDisplayAsPercentage). nil si le client ne sait pas.
local function Brush(parent, file)
	local ok, cd = pcall(CreateFrame, "Cooldown", nil, parent)
	if not ok or type(cd) ~= "table" or type(cd.SetSwipeTexture) ~= "function" or type(cd.Pause) ~= "function" then
		return nil
	end
	cd:SetPoint("CENTER", parent, "CENTER", 0, 0)
	if cd.EnableMouse then cd:EnableMouse(false) end
	cd:SetSwipeTexture(file)
	cd:SetSwipeColor(Color(Theme.SHINY, 1))
	if cd.SetReverse then cd:SetReverse(true) end                -- la part balayée est celle qui s'éclaire
	if cd.SetDrawEdge then cd:SetDrawEdge(false) end
	if cd.SetDrawBling then cd:SetDrawBling(false) end
	if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
	cd.noCooldownCount = true                                     -- OmniCC et ses semblables
	cd:Hide()
	return cd
end

-- Éclaire la part [a1, a2] (degrés, 0 = haut, sens des aiguilles). Le
-- balayage d'un Cooldown tourne comme une texture, dans le sens inverse des
-- aiguilles (vérifié en jeu sur Forever, 2026-12-01 : la documentation disait
-- l'inverse) : la rotation est donc négative.
local function Light(cd, a1, a2)
	if not cd then return end
	if cd.SetRotation then cd:SetRotation(-math.rad(a1 % 360)) end
	cd:Pause()
	local now = GetTime()
	cd:SetCooldown(now - 100 * math.min((a2 - a1) / 360, 0.9999), 100)
	cd:Show()
end

function ns:ShamanWheelCanvas(parent, strata)
	local frame = CreateFrame("Frame", nil, parent)
	if strata then frame:SetFrameStrata(strata) end
	frame:SetSize(2 * ns.SHAMAN_WHEEL.outer, 2 * ns.SHAMAN_WHEEL.outer)
	frame.lines, frame.icons, frame.art = {}, {}, {}
	local art = ns.SHAMAN_WHEEL_ART
	local function Atlas(host, key, layer, sub)
		local tex = host:CreateTexture(nil, layer, nil, sub)
		local ok = Theme.HasAtlas and Theme.HasAtlas(art[key]) and pcall(tex.SetAtlas, tex, art[key])
		if not ok then tex:Hide(); return nil end
		tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
		return tex
	end
	local function File(host, name, layer, sub)
		local tex = host:CreateTexture(nil, layer, nil, sub)
		tex:SetTexture(TEXTURES .. name)
		tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
		return tex
	end
	-- le fond (canevas) : ombre portée, anneau doré, notre disque par-dessus
	frame.art.bg = Atlas(frame, "bg", "BACKGROUND", -8)
	frame.art.ring = Atlas(frame, "ring", "BACKGROUND", -6)
	frame.art.disc = File(frame, "roue_disque", "BACKGROUND", -4)
	frame.art.disc:SetVertexColor(Color(Theme.INK, 0.94))
	-- la lumière d'une case du bord
	frame.lightOut = Brush(frame, TEXTURES .. "roue_part_ext")
	-- le milieu : filet d'or, plaque claire, anneau du centre, traits
	frame.mid = CreateFrame("Frame", nil, frame)
	frame.mid:SetAllPoints(frame)
	frame.art.midRing = Atlas(frame.mid, "ring", "BACKGROUND", 0)
	frame.art.midDisc = File(frame.mid, "roue_disque", "BACKGROUND", 2)
	frame.art.midDisc:SetVertexColor(Color(Theme.ROW_ALT, 1))
	frame.art.hub = Atlas(frame.mid, "hub", "BORDER", 0)
	frame.art.close = Atlas(frame.mid, "close", "ARTWORK", 2)
	frame.art.closeIcon = Atlas(frame.mid, "closeIcon", "ARTWORK", 4)
	frame.art.recallIcon = frame.mid:CreateTexture(nil, "ARTWORK", nil, 4)
	frame.art.recallIcon:SetPoint("CENTER", frame, "CENTER", 0, 0)
	frame.art.recallIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	frame.art.recallIcon:Hide()
	frame.art.pointer = Atlas(frame.mid, "pointer", "OVERLAY", 0)
	-- la lumière du favori
	frame.lightIn = Brush(frame, TEXTURES .. "roue_part_int")
	frame.lineHost = frame.mid
	frame.hasArt = frame.art.ring ~= nil and frame.art.midRing ~= nil
	frame.hasLight = frame.hasArt and frame.lightOut ~= nil and frame.lightIn ~= nil
	if not frame.hasArt then
		-- repli : le dessin au trait, sur un disque sombre
		for key, tex in pairs(frame.art) do if tex.Hide then tex:Hide() end end
		frame.art = { disc = frame.art.disc }
		frame.art.disc:Show()
		frame.art.disc:SetVertexColor(Color(Theme.INK, Theme.SHADE.strong))
	end
	if frame.art.close then frame.art.close:Hide() end
	if frame.art.pointer then frame.art.pointer:Hide() end
	-- le centre au trait (repli) : « Annuler »
	frame.hub = frame.mid:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.hub:SetPoint("CENTER", frame, "CENTER", 0, 0)
	frame.hub:SetTextColor(Color(Theme.MUTED_LIGHT))
	-- la plaque du nom
	local plate = CreateFrame("Frame", nil, frame)
	plate:SetSize(220, 44)
	plate.bg = plate:CreateTexture(nil, "BACKGROUND")
	plate.bg:SetAllPoints()
	plate.bg:SetColorTexture(Color(Theme.INK, 0.94))
	plate.name = plate:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	plate.name:SetPoint("TOP", plate, "TOP", 0, -6)
	plate.name:SetTextColor(Color(Theme.PARCHMENT))
	plate.sub = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	plate.sub:SetPoint("TOP", plate.name, "BOTTOM", 0, -3)
	plate:Hide()
	frame.plate = plate
	return frame
end

local function IconAt(frame, index)
	local icon = frame.icons[index]
	if icon then return icon end
	icon = CreateFrame("Frame", nil, frame)
	-- le halo de l'icône visée : une texture de l'icône (au-dessus des lumières)
	icon.halo = icon:CreateTexture(nil, "BACKGROUND")
	icon.halo:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	icon.halo:SetBlendMode("ADD")
	icon.halo:SetVertexColor(Color(Theme.SHINY))
	icon.halo:SetPoint("CENTER")
	icon.halo:Hide()
	icon.tex = icon:CreateTexture(nil, "ARTWORK")
	icon.tex:SetAllPoints()
	icon.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	icon.band = icon:CreateTexture(nil, "BORDER")
	icon.band:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -1)
	icon.band:SetPoint("TOPRIGHT", icon, "BOTTOMRIGHT", 0, -1)
	icon.band:SetHeight(3)
	-- anneau du totem déjà posé
	icon.ring = icon:CreateTexture(nil, "OVERLAY")
	icon.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	icon.ring:SetBlendMode("ADD")
	icon.ring:SetPoint("CENTER")
	icon.ring:Hide()
	icon.minis = {}
	frame.icons[index] = icon
	return icon
end

-- Les petites icônes d'un Appel (bêta 8) : les totems que sa page de la barre
-- de totems du jeu posera, sur un arc près de la limite des couronnes. Elles
-- tiennent à l'icône (au-dessus des lumières) mais se posent sur le canevas :
-- l'icône peut grossir sans les déplacer.
local function Minis(frame, icon, place, list, scale)
	local w = ns.SHAMAN_WHEEL
	for _, mini in ipairs(icon.minis) do mini:Hide() end
	for k, texture in ipairs(list or {}) do
		local mini = icon.minis[k]
		if not mini then
			mini = icon:CreateTexture(nil, "ARTWORK")
			mini:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			icon.minis[k] = mini
		end
		local x, y = Polar(w.miniAt * scale, place.angle + (k - (#list + 1) / 2) * w.miniStep)
		mini:SetSize(w.mini * scale, w.mini * scale)
		mini:ClearAllPoints()
		mini:SetPoint("CENTER", frame, "CENTER", x, y)
		mini:SetTexture(texture)
		mini:Show()
	end
end

-- Les traits : un pool par groupe (« base » redessiné avec la roue, « focus »
-- avec la part visée) ; un trait = une ligne du client (CreateLine), posée sur
-- le cadre du milieu (frame.lineHost), même centre que le canevas
local function Segment(frame, group, x1, y1, x2, y2, color, alpha, thickness, layer)
	local host = frame.lineHost or frame
	if type(host.CreateLine) ~= "function" then return end
	local pool = frame.lines[group]
	if not pool then pool = { used = 0 }; frame.lines[group] = pool end
	pool.used = pool.used + 1
	local line = pool[pool.used]
	if not line then
		line = host:CreateLine(nil, layer or "BORDER", nil, 2)
		pool[pool.used] = line
	end
	line:SetThickness(thickness or 1)
	line:SetColorTexture(Color(color or Theme.EDGE, alpha or 0.9))
	line:SetStartPoint("CENTER", frame, x1, y1)
	line:SetEndPoint("CENTER", frame, x2, y2)
	line:Show()
end

local function Clear(frame, group)
	local pool = frame.lines[group]
	if not pool then return end
	for i = 1, #pool do pool[i]:Hide() end
	pool.used = 0
end

-- Un arc (angles en degrés, 0 = haut) en segments de 7,5° au plus
local function Arc(frame, group, radius, a1, a2, color, alpha, thickness, layer)
	local steps = math.max(2, math.ceil(math.abs(a2 - a1) / 7.5))
	local px, py = Polar(radius, a1)
	for i = 1, steps do
		local x, y = Polar(radius, a1 + (a2 - a1) * i / steps)
		Segment(frame, group, px, py, x, y, color, alpha, thickness, layer)
		px, py = x, y
	end
end

local function Radial(frame, group, angle, r1, r2, color, alpha, thickness, layer)
	local x1, y1 = Polar(r1, angle)
	local x2, y2 = Polar(r2, angle)
	Segment(frame, group, x1, y1, x2, y2, color, alpha, thickness, layer)
end

-- Les niveaux des cadres (les lumières sont des cadres : ordre explicite)
local function Levels(frame)
	local base = frame:GetFrameLevel() or 1
	if frame.lightOut then frame.lightOut:SetFrameLevel(base + 1) end
	frame.mid:SetFrameLevel(base + 2)
	if frame.lightIn then frame.lightIn:SetFrameLevel(base + 3) end
	for _, icon in ipairs(frame.icons) do icon:SetFrameLevel(base + 4) end
	frame.plate:SetFrameLevel(base + 6)
	frame.baseLevel = base
end

-- Dessine les secteurs sur le canevas, à l'échelle `scale` ; `quick` : les
-- raccourcis de la couronne du milieu (nil : un favori par élément)
function ns:ShamanWheelPaint(frame, sectors, scale, quick)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	frame.quick = quick
	local count = #sectors
	local _, rOuter = self:ShamanWheelRadii(sectors)
	local rDead, rIn, rOut = w.dead * scale, w.inner * scale, rOuter * scale
	frame:SetSize(2 * rOut, 2 * rOut)
	frame.rOut = rOut
	Levels(frame)
	Clear(frame, "base")
	Clear(frame, "focus")
	local art = frame.hasArt and frame.art or nil
	local function Size(tex, d) if tex then tex:SetSize(d, d) end end
	if art then
		local rim = ns.SHAMAN_WHEEL_RIM * scale
		Size(art.bg, 2 * rOut * 1.45)
		Size(art.ring, 2 * (rOut + rim) / 0.998)
		Size(art.disc, 2 * rOut * 128 / 127)
		Size(art.midRing, 2 * (rIn + 2.5 * scale) / 0.998)
		Size(art.midDisc, 2 * rIn * 128 / 127)
		Size(art.hub, 2 * rDead / 0.95)
		Size(art.close, 2 * rDead / 0.945)
		Size(art.closeIcon, 20 * scale)
		Size(art.recallIcon, 24 * scale)
		Size(frame.lightOut, 2 * rOut * 128 / 127)
		Size(frame.lightIn, 2 * rIn * 64 / 63)
		if art.pointer then art.pointer:SetSize(84 * rDead / 22.6, 84 * rDead / 22.6) end
	else
		Size(art and art.disc or frame.art.disc, 2 * rOut * 128 / 127)
		-- les trois cercles : moyeu, limite des couronnes, bord
		Arc(frame, "base", rDead, 0, 360, Theme.EDGE, 0.9)
		Arc(frame, "base", rIn, 0, 360, Theme.EDGE, 0.9)
		Arc(frame, "base", rOut, 0, 360, Theme.EDGE, 0.9)
	end
	local sepMain, sepPart = art and Theme.GOLD_SOFT or Theme.EDGE, art and Theme.GOLD_SOFT or Theme.EDGE_SOFT
	local sepMainA, sepPartA = art and 0.55 or 1, art and 0.3 or 1
	if count > 0 then
		local span = 360 / count
		for q, sector in ipairs(sectors) do
			local center = (q - 1) * span
			local a1, a2 = center - span / 2, center + span / 2
			-- sans l'habit du jeu : l'arc de l'élément au bord
			if not art then
				local tone = Theme.ELEMENT and Theme.ELEMENT[sector.element] or Theme.TEXT
				Arc(frame, "base", rOut - 2 * scale, a1 + (count > 1 and 1.5 or 0), a2 - (count > 1 and 1.5 or 0), tone,
					sector.locked and 0.35 or 0.95, 3 * scale)
			end
			-- la séparation des éléments (deux couronnes ; raccourcis : celle du bord seulement)
			if count > 1 then
				Radial(frame, "base", a1, quick and (rIn + (art and 2.5 or 0) * scale) or (rDead + (art and 1 or 0) * scale), rOut,
					sepMain, sepMainA, 1.5)
			end
			-- les séparations des totems (couronne extérieure)
			local k = #sector.totems
			if k > 1 then
				for n = 1, k do
					local b1 = count == 1 and ((n - 1) * 360 / k - 180 / k) or (a1 + (n - 1) * span / k)
					if count == 1 or n > 1 then
						Radial(frame, "base", b1, rIn + (art and 2.5 or 0) * scale, rOut, sepPart, sepPartA, 1)
					end
				end
			end
		end
		-- bêta 8, raccourcis : la couronne du milieu en quatre quarts fixes
		if quick then
			for k = 0, 3 do
				Radial(frame, "base", 45 + 90 * k, rDead + (art and 1 or 0) * scale, rIn, sepMain, sepMainA, 1.5)
			end
		end
	end
	-- le centre : la croix (ou le Rappel totémique) ; au trait : « Annuler »
	local recall = ns.shamanWheel and ns.shamanWheel.attrs and ns.shamanWheel.attrs.center == "recall"
	-- bêta 8 : le sort du centre (Rappel totémique ou Appel des éléments)
	local spec = recall and ns.SHAMAN_CENTER_SPELLS[self:DB().shamanWheelCenter or "none"] or nil
	if not spec then recall = false end
	frame.recall = recall
	frame.centerName = spec and (self:ShamanSpellName(spec.spell) or L.SHAMAN_WHEEL_RECALL) or nil
	if art then
		frame.hub:Hide()
		local icon = spec and self:ShamanSpellIcon(spec.spell) or nil
		if art.recallIcon then
			if icon then art.recallIcon:SetTexture(icon) end
			Shown(art.recallIcon, recall and icon ~= nil and count > 0)
		end
		if art.closeIcon then Shown(art.closeIcon, not (recall and icon) and count > 0) end
		for _, tex in ipairs({ art.closeIcon, art.recallIcon }) do
			if tex then tex:SetDesaturated(true); tex:SetAlpha(0.6) end
		end
	else
		frame.hub:SetText(recall and frame.centerName or L.SHAMAN_WHEEL_CANCEL)
		Shown(frame.hub, count > 0)
	end
	-- les icônes
	for _, icon in ipairs(frame.icons) do icon:Hide() end
	frame.places = self:ShamanWheelLayout(sectors, scale, quick)
	local posed = {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do posed[element] = self.ShamanPlaced and self:ShamanPlaced(element) end
	for index, place in ipairs(frame.places) do
		local icon = IconAt(frame, index)
		local slot = place.quick
		local size = (slot and slot.kind == "call" and w.callIcon or place.fav and w.favIcon or w.icon) * scale
		icon.size = size
		icon:SetSize(size, size)
		icon:SetFrameLevel((frame.baseLevel or 1) + 4)
		local px, py = Polar(place.radius, place.angle)
		icon:ClearAllPoints()
		icon:SetPoint("CENTER", frame, "CENTER", px, py)
		icon.tex:SetTexture((place.totem and place.totem.icon) or (slot and slot.icon) or 134400)
		icon.tex:SetDesaturated(place.locked and true or false)
		icon:SetAlpha(place.locked and Theme.DIM_ALPHA or 1)
		-- la bande de l'élément et l'anneau « déjà posé » : pour un totem seulement
		icon.band:SetColorTexture(Color(Theme.ELEMENT and Theme.ELEMENT[place.element] or Theme.TEXT))
		Shown(icon.band, place.totem ~= nil)
		place.posed = place.totem ~= nil and posed[place.element] ~= nil and posed[place.element] == place.totem.key
		icon.ring:SetSize(size * 1.6, size * 1.6)
		icon.ring:SetVertexColor(Color(Theme.ELEMENT and Theme.ELEMENT[place.element] or Theme.TEXT))
		Shown(icon.ring, place.posed)
		-- un Appel : en petit, les totems qu'il posera
		local set = slot and slot.kind == "call" and slot.usable and self.ShamanCallSet and self:ShamanCallSet(slot.page) or nil
		place.count = set and #set or nil
		Minis(frame, icon, place, set, scale)
		icon.halo:Hide()
		icon.place = place
		icon:Show()
	end
	if frame.lightOut then frame.lightOut:Hide() end
	if frame.lightIn then frame.lightIn:Hide() end
	frame.plate:Hide()
	frame.current = nil
	frame.scaleUsed = scale
end

-- Éclaire la part `part` ("fav<q>", "s<q>_<n>", "center", "recall" ou rien) ;
-- `plateUp` : plaque au-dessus du disque
function ns:ShamanWheelFocus(frame, part, plateUp)
	if part == frame.current then return end
	frame.current = part
	local scale = frame.scaleUsed or 1
	local art = frame.hasArt and frame.art or nil
	local found
	for _, icon in ipairs(frame.icons) do
		local on = icon:IsShown() and icon.place and icon.place.part == part
		if on then found = icon end
		-- l'icône visée grossit (18 %) et passe au-dessus des autres
		if icon.size then
			local size = on and icon.size * 1.18 or icon.size
			icon:SetSize(size, size)
			icon.halo:SetSize(size * 1.7, size * 1.7)
			Shown(icon.halo, on)
			icon:SetFrameLevel((frame.baseLevel or 1) + (on and 5 or 4))
		end
	end
	local plate = frame.plate
	plate:ClearAllPoints()
	local gap = (ns.SHAMAN_WHEEL_RIM + 10) * scale
	if plateUp then plate:SetPoint("BOTTOM", frame, "TOP", 0, gap) else plate:SetPoint("TOP", frame, "BOTTOM", 0, -gap) end
	Clear(frame, "focus")
	if frame.lightOut then frame.lightOut:Hide() end
	if frame.lightIn then frame.lightIn:Hide() end
	if art and art.pointer then art.pointer:Hide() end
	if art and art.close then art.close:Hide() end
	-- le centre visé : la croix (ou le Rappel) s'allume, la plaque le dit
	local center = part == "center" or part == "recall"
	if art then
		for _, tex in ipairs({ art.closeIcon, art.recallIcon }) do
			if tex then tex:SetDesaturated(not center); tex:SetAlpha(center and 1 or 0.6) end
		end
	end
	if center then
		if art and art.close then art.close:Show() end
		-- le Rappel au centre ; ailleurs (pas bougé, trop loin) : « Annuler »
		local recall = part == "recall" or (part == "center" and frame.recall and not frame.cancelZone)
		plate.name:SetText(recall and (frame.centerName or L.SHAMAN_WHEEL_RECALL) or L.SHAMAN_WHEEL_CANCEL)
		plate.sub:SetText(recall and L.SHAMAN_WHEEL_RECALL_HELP or L.SHAMAN_WHEEL_CANCEL_HELP)
		plate.sub:SetTextColor(Color(Theme.MUTED_LIGHT))
		plate:SetWidth(math.max(160, (plate.sub:GetStringWidth() or 0) + 20))
		plate:Show()
		return
	end
	if not found then
		-- bêta 8 : une place de raccourci sans icône (vide), montrée depuis la page : son quart s'éclaire
		local index = frame.quick and type(part) == "string" and tonumber(part:match("^quick(%d)$")) or nil
		if index and frame.hasLight then
			local w, mid = ns.SHAMAN_WHEEL, (index - 1) * 90
			Light(frame.lightIn, mid - 45, mid + 45)
			Radial(frame, "focus", mid - 45, w.dead * scale, w.inner * scale, Theme.SHINY, 0.9, 1.5, "ARTWORK")
			Radial(frame, "focus", mid + 45, w.dead * scale, w.inner * scale, Theme.SHINY, 0.9, 1.5, "ARTWORK")
		end
		plate:Hide()
		return
	end
	local p = found.place
	if frame.hasLight then
		-- la case, et elle seule : balayage figé, deux traits sur ses côtés
		Light((p.fav or p.quick) and frame.lightIn or frame.lightOut, p.a1, p.a2)
		if p.a2 - p.a1 < 359.9 then
			Radial(frame, "focus", p.a1, p.r1, p.r2, Theme.SHINY, 0.9, 1.5, "ARTWORK")
			Radial(frame, "focus", p.a2, p.r1, p.r2, Theme.SHINY, 0.9, 1.5, "ARTWORK")
		end
		if art.pointer and art.pointer.SetRotation then
			art.pointer:SetRotation(math.rad(90 - (p.a1 + p.a2) / 2))
			art.pointer:Show()
		end
	elseif p.a1 then
		-- repli au trait : le contour doré de la part
		local gold = Theme.GOLD_LIGHT
		Arc(frame, "focus", p.r1, p.a1, p.a2, gold, 1, 2, "OVERLAY")
		Arc(frame, "focus", p.r2, p.a1, p.a2, gold, 1, 2, "OVERLAY")
		if p.a2 - p.a1 < 359.9 then
			Radial(frame, "focus", p.a1, p.r1, p.r2, gold, 1, 2, "OVERLAY")
			Radial(frame, "focus", p.a2, p.r1, p.r2, gold, 1, 2, "OVERLAY")
		end
	end
	local name, sub = self:ShamanWheelPlateText(p)
	plate.name:SetText(name)
	plate.sub:SetText(sub)
	plate.sub:SetTextColor(Color(p.element and Theme.ELEMENT and Theme.ELEMENT[p.element] or (p.quick and Theme.MUTED_LIGHT) or Theme.TEXT))
	plate:SetWidth(math.max(160, (plate.name:GetStringWidth() or 0) + 28, (plate.sub:GetStringWidth() or 0) + 20))
	plate:Show()
end

-- La part visée à (dx, dy) du centre (sx, sy : depuis le point d'appui) :
-- celle de l'extrait sécurisé, ou "center" quand le relâchement n'en
-- lancerait aucune (le moyeu, pas bougé, trop loin). Rend aussi true quand
-- c'est une zone d'annulation hors du moyeu.
function ns:ShamanWheelPartAt(dx, dy, attrs, sx, sy)
	local part = ns.ShamanWheelPick(dx, dy, AttrReader(attrs), sx, sy)
	if part then return part, false end
	if not (attrs and (attrs.sectors or 0) > 0) then return nil, false end
	local dist = math.sqrt(dx * dx + dy * dy)
	if dist < (attrs.dead or 0) then return "center", false end
	local still = attrs.still or 0
	if sx and (sx * sx + sy * sy) < still * still then return "center", true end
	if (attrs.far or 0) > 0 and dist > attrs.far then return "center", true end
	-- bêta 8, raccourcis : une place vide de la couronne du milieu
	if attrs.quick and dist < (attrs.inner or 0) then return "center", true end
	return nil, false
end

-- ---------------------------------------------------------------------------
-- La roue en jeu
-- ---------------------------------------------------------------------------
local view

-- Ouvre la roue au point (x, y), en fractions de l'écran ; (px, py) : le
-- curseur à l'appui (la roue peut avoir été ramenée dans l'écran)
function ns:ShamanWheelOpen(x, y, px, py)
	local wheel = ns.shamanWheel
	if not view then
		view = self:ShamanWheelCanvas(UIParent, "DIALOG")
		view:SetScript("OnUpdate", function() ns:ShamanWheelTrack() end)
	end
	local uiW, uiH = UIParent:GetWidth(), UIParent:GetHeight()
	self:ShamanWheelPaint(view, wheel.sectors or {}, wheel.scale or 1, wheel.quick)
	view:ClearAllPoints()
	view:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * uiW, y * uiH)
	view.cx, view.cy = x * uiW, y * uiH
	view.px, view.py = (px or x) * uiW, (py or y) * uiH
	view:Show()
end

-- Ferme la roue (`cancelled` : clic droit ou Échap, rien ne part)
function ns:ShamanWheelClose(cancelled)
	if view then
		ns.shamanWheel.lastPart = cancelled and "cancelled" or view.current
		view:Hide()
	end
end

-- La part sous le curseur : éclairée, nommée sur la plaque
function ns:ShamanWheelTrack()
	local frame = view
	if not frame or not frame:IsShown() then return end
	local cx, cy = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	cx, cy = cx / s, cy / s
	local part, zone = self:ShamanWheelPartAt(cx - frame.cx, cy - frame.cy, ns.shamanWheel.attrs,
		cx - (frame.px or frame.cx), cy - (frame.py or frame.cy))
	if zone ~= frame.cancelZone then frame.current = "?" end
	frame.cancelZone = zone
	self:ShamanWheelFocus(frame, part, frame.cy < UIParent:GetHeight() * 0.3)
end

if ns.Mark then ns.Mark("ShamanWheelView") end
