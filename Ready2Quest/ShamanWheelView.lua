-- ShamanWheelView.lua -- Ready2Quest 2.2.0 : le dessin de la roue des totems
--
-- Hors code sécurisé : l'extrait du bouton (ShamanWheel.lua) appelle
-- WheelOpen à l'appui et WheelClose au relâchement ; entre les deux, la part
-- sous le curseur s'éclaire, calculée par le même texte de géométrie que
-- l'extrait (ns.ShamanWheelPick). Le dessin ne décide rien : c'est le bouton
-- qui lance.
--
-- 2.2.0 bêta 1 (R1) : le plus simple qui réponde aux vérifications en jeu :
-- icônes des totems (celles du client, par identifiant), filets des secteurs,
-- couleur de l'élément sous chaque icône, cadre doré sur la part visée, plaque
-- du nom sous la roue. Le dessin final des couronnes vient en R3.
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
			radius = rFav, fav = true, locked = sector.locked }
		local k = #sector.totems
		for n, totem in ipairs(sector.totems) do
			local angle
			if count == 1 then
				angle = (n - 1) * 360 / k
			else
				angle = center - span / 2 + (n - 0.5) * span / k
			end
			places[#places + 1] = { part = "s" .. q .. "_" .. n, element = sector.element, totem = totem,
				angle = angle % 360, radius = rOut, locked = sector.locked }
		end
	end
	return places
end

-- un faux « owner » qui lit les attributs posés (pour la géométrie hors code sécurisé)
local function AttrReader(attrs)
	return { GetAttribute = function(_, key) return attrs and attrs[key] end }
end
ns.ShamanWheelAttrReader = AttrReader

local function Color(token, alpha)
	local c = token or Theme.TEXT
	return c[1], c[2], c[3], alpha or 1
end

local view

local function Build()
	if view then return view end
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:SetFrameStrata("DIALOG")
	frame:SetSize(2 * ns.SHAMAN_WHEEL.outer, 2 * ns.SHAMAN_WHEEL.outer)
	frame:Hide()
	-- le disque sombre des deux couronnes (voile de l'encre du thème)
	frame.disc = frame:CreateTexture(nil, "BACKGROUND")
	frame.disc:SetAllPoints()
	frame.disc:SetColorTexture(Color(Theme.INK, Theme.SHADE.mid))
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
	-- la plaque du nom
	local plate = CreateFrame("Frame", nil, frame)
	plate:SetSize(220, 44)
	plate.bg = plate:CreateTexture(nil, "BACKGROUND")
	plate.bg:SetAllPoints()
	plate.bg:SetColorTexture(Color(Theme.INK, 0.92))
	plate.name = plate:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	plate.name:SetPoint("TOP", plate, "TOP", 0, -6)
	plate.name:SetTextColor(Color(Theme.PARCHMENT))
	plate.sub = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	plate.sub:SetPoint("TOP", plate.name, "BOTTOM", 0, -3)
	plate.sub:SetTextColor(Color(Theme.TEXT))
	plate:Hide()
	frame.plate = plate
	-- la part visée : un cadre doré
	frame.focus = frame:CreateTexture(nil, "OVERLAY")
	frame.focus:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	frame.focus:SetBlendMode("ADD")
	frame.focus:SetVertexColor(Color(Theme.GOLD_LIGHT))
	frame.focus:Hide()
	frame:SetScript("OnUpdate", function() ns:ShamanWheelTrack() end)
	view = frame
	return view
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
	frame.icons[index] = icon
	return icon
end

local function LineAt(frame, index)
	local line = frame.lines[index]
	if line then return line end
	if type(frame.CreateLine) ~= "function" then return nil end
	line = frame:CreateLine(nil, "BORDER")
	line:SetThickness(1)
	line:SetColorTexture(Color(Theme.EDGE, 0.9))
	frame.lines[index] = line
	return line
end

local function Polar(radius, angle)
	local rad = math.rad(angle)
	return radius * math.sin(rad), radius * math.cos(rad)
end

-- Ouvre la roue au point (x, y), en fractions de l'écran
function ns:ShamanWheelOpen(x, y)
	local wheel = ns.shamanWheel
	local frame = Build()
	local scale = wheel.scale or 1
	local w = ns.SHAMAN_WHEEL
	local sectors = wheel.sectors or {}
	local uiW, uiH = UIParent:GetWidth(), UIParent:GetHeight()
	frame:SetScale(1)
	frame:SetSize(2 * w.outer * scale, 2 * w.outer * scale)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * uiW, y * uiH)
	frame.cx, frame.cy = x * uiW, y * uiH
	-- les filets des secteurs (deux couronnes) et la limite des couronnes
	for _, line in ipairs(frame.lines) do line:Hide() end
	local count = #sectors
	local n = 0
	if count > 1 then
		local span = 360 / count
		for q = 1, count do
			local a = (q - 1) * span - span / 2
			n = n + 1
			local line = LineAt(frame, n)
			if line then
				local x1, y1 = Polar(w.dead * scale, a)
				local x2, y2 = Polar(w.outer * scale, a)
				line:SetStartPoint("CENTER", frame, x1, y1)
				line:SetEndPoint("CENTER", frame, x2, y2)
				line:Show()
			end
		end
	end
	-- les icônes
	for _, icon in ipairs(frame.icons) do icon:Hide() end
	frame.places = self:ShamanWheelLayout(sectors, scale)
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
		icon.place = place
		icon:Show()
	end
	frame.focus:Hide()
	frame.plate:Hide()
	frame.current = nil
	frame:Show()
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
	local wheel = ns.shamanWheel
	local cx, cy = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	local dx, dy = cx / s - frame.cx, cy / s - frame.cy
	local part = ns.ShamanWheelPick(dx, dy, AttrReader(wheel.attrs)) or nil
	if part == frame.current then return end
	frame.current = part
	local found
	for _, icon in ipairs(frame.icons) do
		if icon:IsShown() and icon.place and icon.place.part == part then found = icon end
	end
	local plate = frame.plate
	plate:ClearAllPoints()
	-- sous la roue, au-dessus si la roue est en bas de l'écran
	if frame.cy < UIParent:GetHeight() * 0.3 then
		plate:SetPoint("BOTTOM", frame, "TOP", 0, 6)
	else
		plate:SetPoint("TOP", frame, "BOTTOM", 0, -6)
	end
	if not found then
		frame.focus:Hide()
		plate:Hide()
		return
	end
	frame.focus:ClearAllPoints()
	frame.focus:SetPoint("CENTER", found, "CENTER")
	local size = found:GetWidth() * 1.7
	frame.focus:SetSize(size, size)
	frame.focus:Show()
	local place = found.place
	plate.name:SetText(place.totem.name or "?")
	local sub = L[ELEMENT_LABEL[place.element]]
	if place.fav then sub = sub .. " · " .. L.SHAMAN_WHEEL_FAV end
	if place.locked then sub = sub .. " · " .. L.SHAMAN_WHEEL_NOITEM end
	plate.sub:SetText(sub)
	plate.sub:SetTextColor(Color(Theme.ELEMENT and Theme.ELEMENT[place.element] or Theme.TEXT))
	plate:SetWidth(math.max(160, (plate.name:GetStringWidth() or 0) + 28))
	plate:Show()
end

if ns.Mark then ns.Mark("ShamanWheelView") end
