-- ShamanWheelView.lua -- Ready2Quest 2.2.0 : le dessin de la roue des totems
--
-- Hors code sécurisé : l'extrait du bouton (ShamanWheel.lua) appelle
-- WheelOpen à l'appui et WheelClose au relâchement ; entre les deux, la part
-- sous le curseur s'éclaire, calculée par le même texte de géométrie que
-- l'extrait (ns.ShamanWheelPick). Le dessin ne décide rien : c'est le bouton
-- qui lance.
--
-- Un « canevas » sert deux fois : la roue en jeu (plein écran, sous le
-- curseur) et l'aperçu de la page Ma classe › Roue des totems (survolé à la
-- souris). Icônes des totems (celles du client, par identifiant), filets des
-- secteurs, couleur de l'élément sous chaque icône, cadre doré sur la part
-- visée, anneau sur le totem déjà posé, plaque du nom et de l'effet.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end
local L = ns.L
local Theme = ns.Theme

local ELEMENT_LABEL = { earth = "ELEMENT_EARTH", fire = "ELEMENT_FIRE", water = "ELEMENT_WATER", air = "ELEMENT_AIR" }

-- Les places des icônes : favori au milieu de la couronne intérieure, chaque
-- totem au milieu de sa part dans la couronne extérieure. Angle 0 = haut,
-- sens des aiguilles. Rend { { part, element, totem, angle, radius, fav } }.
function ns:ShamanWheelLayout(sectors, scale)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	local places = {}
	local count = #sectors
	if count == 0 then return places end
	local span = 360 / count
	local rFav, rOut = (w.dead + w.inner) / 2 * scale, (w.inner + w.outer) / 2 * scale
	for q, sector in ipairs(sectors) do
		local center = (q - 1) * span
		places[#places + 1] = { part = "fav" .. q, element = sector.element, totem = sector.fav, angle = center,
			radius = rFav, fav = true, locked = sector.locked,
			a1 = center - span / 2, a2 = center + span / 2, r1 = w.dead * scale, r2 = w.inner * scale }
		local k = #sector.totems
		for n, totem in ipairs(sector.totems) do
			local angle, width
			if count == 1 then
				angle, width = (n - 1) * 360 / k, 360 / k
			else
				angle, width = center - span / 2 + (n - 0.5) * span / k, span / k
			end
			places[#places + 1] = { part = "s" .. q .. "_" .. n, element = sector.element, totem = totem,
				angle = angle % 360, radius = rOut, locked = sector.locked,
				a1 = angle - width / 2, a2 = angle + width / 2, r1 = w.inner * scale, r2 = w.outer * scale }
		end
	end
	return places
end

-- Les images de roue du client Forever (UiTextureAtlasMember, build
-- 1.60.1.70753) : le fond et la part choisie de la roue radiale du jeu, les
-- anneaux dorés du cadran des spécialisations de métier
ns.SHAMAN_WHEEL_ART = {
	bg      = "radial_wheel_bg",                    -- fond rond ombré
	inner   = "radial_wheel_barbg_cooldown",        -- limite des couronnes
	ring    = "specdial_outer_titanlinering",       -- bord doré ciselé
	hub     = "specdial_center_outerring",          -- petit anneau du centre
	wedge   = "radial_wheel_select_wedge_count_4",  -- la part visée (un quart : resserré)
	pointer = "radial_wheel_select_pointer",        -- la flèche au bord
}

-- un faux « owner » qui lit les attributs posés (pour la géométrie hors code sécurisé)
local function AttrReader(attrs)
	return { GetAttribute = function(_, key) return attrs and attrs[key] end }
end
ns.ShamanWheelAttrReader = AttrReader

-- Le texte de la plaque : nom, puis élément, effet, favori, déjà posé,
-- objet-totem manquant
function ns:ShamanWheelPlateText(place)
	if not place then return nil end
	local parts = { L[ELEMENT_LABEL[place.element]] }
	local fx = place.totem and place.totem.key and L["SHAMAN_FX_" .. place.totem.key]
	if fx and fx ~= "SHAMAN_FX_" .. place.totem.key then parts[#parts + 1] = fx end
	if place.fav then parts[#parts + 1] = L.SHAMAN_WHEEL_FAV end
	if place.posed then parts[#parts + 1] = L.SHAMAN_WHEEL_POSED end
	if place.locked then parts[#parts + 1] = L.SHAMAN_WHEEL_NOITEM end
	return (place.totem and place.totem.name) or "?", table.concat(parts, " · ")
end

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

-- Un canevas posé sur `parent` ; `plateBelow` : plaque sous le disque
function ns:ShamanWheelCanvas(parent, strata)
	local frame = CreateFrame("Frame", nil, parent)
	if strata then frame:SetFrameStrata(strata) end
	frame:SetSize(2 * ns.SHAMAN_WHEEL.outer, 2 * ns.SHAMAN_WHEEL.outer)
	frame.disc = frame:CreateTexture(nil, "BACKGROUND")
	frame.disc:SetAllPoints()
	frame.disc:SetColorTexture(Color(Theme.INK, Theme.SHADE.strong))
	-- rond : le masque de portrait du client
	if type(frame.CreateMaskTexture) == "function" then
		pcall(function()
			local mask = frame:CreateMaskTexture()
			mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(frame.disc)
			frame.disc:AddMaskTexture(mask)
		end)
	end
	frame.lines, frame.icons = {}, {}
	-- 2.2.0 bêta 3 : l'habit du jeu (atlas du client, par leur nom ; rien
	-- d'embarqué) ; un atlas absent : le dessin au trait reste
	local art = ns.SHAMAN_WHEEL_ART
	frame.art = {}
	local function Art(key, layer, sub)
		local tex = frame:CreateTexture(nil, layer, nil, sub)
		local ok = Theme.HasAtlas and Theme.HasAtlas(art[key]) and pcall(tex.SetAtlas, tex, art[key])
		if not ok then tex:Hide(); return nil end
		tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
		frame.art[key] = tex
		return tex
	end
	Art("bg", "BACKGROUND", -2)
	Art("inner", "BORDER", 1)
	Art("ring", "ARTWORK", 2)
	Art("hub", "ARTWORK", 2)
	Art("wedge", "ARTWORK", 1)
	Art("pointer", "OVERLAY", 2)
	frame.hasArt = frame.art.bg ~= nil and frame.art.ring ~= nil
	if frame.art.wedge then frame.art.wedge:Hide() end
	if frame.art.pointer then frame.art.pointer:Hide() end
	if frame.hasArt then frame.disc:Hide() end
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
	frame.hub = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.hub:SetPoint("CENTER", frame, "CENTER", 0, 0)
	frame.hub:SetTextColor(Color(Theme.MUTED_LIGHT))
	frame.focus = frame:CreateTexture(nil, "OVERLAY")
	frame.focus:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	frame.focus:SetBlendMode("ADD")
	frame.focus:SetVertexColor(Color(Theme.GOLD_LIGHT))
	frame.focus:Hide()
	return frame
end

local function IconAt(frame, index)
	local icon = frame.icons[index]
	if icon then return icon end
	icon = CreateFrame("Frame", nil, frame)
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
	frame.icons[index] = icon
	return icon
end

-- Les traits : un pool par groupe (« base » redessiné avec la roue, « focus »
-- avec la part visée) ; un trait = une ligne du client (CreateLine)
local function Segment(frame, group, x1, y1, x2, y2, color, alpha, thickness, layer)
	if type(frame.CreateLine) ~= "function" then return end
	local pool = frame.lines[group]
	if not pool then pool = { used = 0 }; frame.lines[group] = pool end
	pool.used = pool.used + 1
	local line = pool[pool.used]
	if not line then
		line = frame:CreateLine(nil, layer or "BORDER")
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

-- Dessine les secteurs sur le canevas, à l'échelle `scale`
function ns:ShamanWheelPaint(frame, sectors, scale)
	local w = ns.SHAMAN_WHEEL
	scale = scale or 1
	frame:SetSize(2 * w.outer * scale, 2 * w.outer * scale)
	Clear(frame, "base")
	Clear(frame, "focus")
	local count = #sectors
	local rDead, rIn, rOut = w.dead * scale, w.inner * scale, w.outer * scale
	local art = frame.hasArt and frame.art or nil
	if art then
		local function Size(tex, d) if tex then tex:SetSize(d, d) end end
		Size(art.bg, 2 * rOut * 1.3)
		Size(art.ring, 2 * rOut + 16 * scale)
		Size(art.inner, 2 * rIn + 12 * scale)
		Size(art.hub, 2 * rDead + 12 * scale)
	else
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
			-- l'arc de l'élément, au bord (sans l'habit du jeu : la couleur est
			-- alors seulement sous les icônes)
			if not art then
				local tone = Theme.ELEMENT and Theme.ELEMENT[sector.element] or Theme.TEXT
				Arc(frame, "base", rOut - 2 * scale, a1 + (count > 1 and 1.5 or 0), a2 - (count > 1 and 1.5 or 0), tone,
					sector.locked and 0.35 or 0.95, 3 * scale)
			end
			-- la séparation des éléments (deux couronnes)
			if count > 1 then Radial(frame, "base", a1, rDead + (art and 6 or 0) * scale, rOut - (art and 6 or 0) * scale, sepMain, sepMainA, 1.5) end
			-- les séparations des totems (couronne extérieure)
			local k = #sector.totems
			if k > 1 then
				for n = 1, k do
					local b1 = count == 1 and ((n - 1) * 360 / k - 180 / k) or (a1 + (n - 1) * span / k)
					if count == 1 or n > 1 then
						Radial(frame, "base", b1, rIn + (art and 6 or 0) * scale, rOut - (art and 7 or 0) * scale, sepPart, sepPartA, 1)
					end
				end
			end
		end
	end
	-- le moyeu dit ce que fait un relâchement au centre
	local recall = ns.shamanWheel and ns.shamanWheel.attrs and ns.shamanWheel.attrs.center == "recall"
	frame.hub:SetText(recall and L.SHAMAN_WHEEL_RECALL or L.SHAMAN_WHEEL_CANCEL)
	Shown(frame.hub, count > 0)
	for _, icon in ipairs(frame.icons) do icon:Hide() end
	frame.places = self:ShamanWheelLayout(sectors, scale)
	local posed = {}
	for _, element in ipairs(ns.SHAMAN_ELEMENTS) do posed[element] = self.ShamanPlaced and self:ShamanPlaced(element) end
	for index, place in ipairs(frame.places) do
		local icon = IconAt(frame, index)
		local size = (place.fav and w.favIcon or w.icon) * scale
		icon:SetSize(size, size)
		local px, py = Polar(place.radius, place.angle)
		icon:ClearAllPoints()
		icon:SetPoint("CENTER", frame, "CENTER", px, py)
		icon.tex:SetTexture(place.totem.icon or 134400)
		icon.tex:SetDesaturated(place.locked and true or false)
		icon:SetAlpha(place.locked and Theme.DIM_ALPHA or 1)
		icon.band:SetColorTexture(Color(Theme.ELEMENT and Theme.ELEMENT[place.element] or Theme.TEXT))
		place.posed = posed[place.element] ~= nil and posed[place.element] == place.totem.key
		icon.ring:SetSize(size * 1.6, size * 1.6)
		icon.ring:SetVertexColor(Color(Theme.ELEMENT and Theme.ELEMENT[place.element] or Theme.TEXT))
		Shown(icon.ring, place.posed)
		icon.place = place
		icon:Show()
	end
	frame.focus:Hide()
	frame.plate:Hide()
	frame.current = nil
	frame.scaleUsed = scale
end

-- Éclaire la part `part` (ou rien) ; `plateUp` : plaque au-dessus du disque
function ns:ShamanWheelFocus(frame, part, plateUp)
	if part == frame.current then return end
	frame.current = part
	local found
	for _, icon in ipairs(frame.icons) do
		if icon:IsShown() and icon.place and icon.place.part == part then found = icon end
	end
	local plate = frame.plate
	plate:ClearAllPoints()
	if plateUp then plate:SetPoint("BOTTOM", frame, "TOP", 0, 6) else plate:SetPoint("TOP", frame, "BOTTOM", 0, -6) end
	Clear(frame, "focus")
	if frame.art and frame.art.wedge then frame.art.wedge:Hide() end
	if frame.art and frame.art.pointer then frame.art.pointer:Hide() end
	if not found then
		frame.focus:Hide()
		plate:Hide()
		return
	end
	local p = found.place
	local wedge, pointer = frame.hasArt and frame.art.wedge, frame.hasArt and frame.art.pointer
	if wedge and p.a1 then
		-- le coin pointe vers la droite, sa pointe au bord gauche : posé au
		-- milieu du rayon visé, tourné vers la part (0 = haut, sens horaire)
		local scale = frame.scaleUsed or 1
		local mid, width = (p.a1 + p.a2) / 2, math.min(p.a2 - p.a1, 150)
		local length = p.r2 + 4 * scale
		local height = math.max(24 * scale, length * 2 * math.tan(math.rad(width / 2)) * 0.84)
		local cx, cy = Polar(length / 2, mid)
		wedge:ClearAllPoints()
		wedge:SetPoint("CENTER", frame, "CENTER", cx, cy)
		wedge:SetSize(length, height)
		if wedge.SetRotation then wedge:SetRotation(-math.rad(mid - 90)) end
		wedge:Show()
		if pointer then
			local px, py = Polar(ns.SHAMAN_WHEEL.outer * scale + 8 * scale, mid)
			pointer:ClearAllPoints()
			pointer:SetPoint("CENTER", frame, "CENTER", px, py)
			pointer:SetSize(40 * scale, 40 * scale)
			if pointer.SetRotation then pointer:SetRotation(-math.rad(mid - 90)) end
			pointer:Show()
		end
	elseif p.a1 then
		local gold = Theme.GOLD_LIGHT
		Arc(frame, "focus", p.r1, p.a1, p.a2, gold, 1, 2, "OVERLAY")
		Arc(frame, "focus", p.r2, p.a1, p.a2, gold, 1, 2, "OVERLAY")
		if p.a2 - p.a1 < 359.9 then
			Radial(frame, "focus", p.a1, p.r1, p.r2, gold, 1, 2, "OVERLAY")
			Radial(frame, "focus", p.a2, p.r1, p.r2, gold, 1, 2, "OVERLAY")
		end
	end
	frame.focus:ClearAllPoints()
	frame.focus:SetPoint("CENTER", found, "CENTER")
	local size = found:GetWidth() * 1.7
	frame.focus:SetSize(size, size)
	frame.focus:Show()
	local name, sub = self:ShamanWheelPlateText(found.place)
	plate.name:SetText(name)
	plate.sub:SetText(sub)
	plate.sub:SetTextColor(Color(Theme.ELEMENT and Theme.ELEMENT[found.place.element] or Theme.TEXT))
	plate:SetWidth(math.max(160, (plate.name:GetStringWidth() or 0) + 28, (plate.sub:GetStringWidth() or 0) + 20))
	plate:Show()
end

-- ---------------------------------------------------------------------------
-- La roue en jeu
-- ---------------------------------------------------------------------------
local view

-- Ouvre la roue au point (x, y), en fractions de l'écran
function ns:ShamanWheelOpen(x, y)
	local wheel = ns.shamanWheel
	if not view then
		view = self:ShamanWheelCanvas(UIParent, "DIALOG")
		view:SetScript("OnUpdate", function() ns:ShamanWheelTrack() end)
	end
	local uiW, uiH = UIParent:GetWidth(), UIParent:GetHeight()
	self:ShamanWheelPaint(view, wheel.sectors or {}, wheel.scale or 1)
	view:ClearAllPoints()
	view:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * uiW, y * uiH)
	view.cx, view.cy = x * uiW, y * uiH
	view:Show()
end

function ns:ShamanWheelClose()
	if view then
		ns.shamanWheel.lastPart = view.current
		view:Hide()
	end
end

-- La part sous le curseur : éclairée, nommée sur la plaque
function ns:ShamanWheelTrack()
	local frame = view
	if not frame or not frame:IsShown() then return end
	local cx, cy = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	local part = ns.ShamanWheelPick(cx / s - frame.cx, cy / s - frame.cy, AttrReader(ns.shamanWheel.attrs)) or nil
	self:ShamanWheelFocus(frame, part, frame.cy < UIParent:GetHeight() * 0.3)
end

if ns.Mark then ns.Mark("ShamanWheelView") end
