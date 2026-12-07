-- ShamanOptions.lua -- Ready2Quest 2.2.0 : Ma classe › Roue des totems
--
-- La page de réglage de la roue (maquette validée le 2026-12-01) : une
-- famille « Ma classe » dans la colonne, pour le chamane seulement ; en haut,
-- l'aperçu de la roue (survolé à la souris) et ses réglages (touche, sous le
-- curseur, taille, relâcher au centre, ajout des nouveaux totems) ; dessous,
-- une colonne par élément : case = dans la roue (geste long), rond = favori
-- (geste court), totem pas encore appris grisé avec son niveau, objet-totem
-- manquant nommé. Le contenu est par personnage (ShamanWheel.lua).
--
-- 2.2.0 bêta 8 : la couronne du milieu se règle : « un favori par élément »
-- (comme avant) ou « mes raccourcis », quatre places fixes (haut, droite,
-- bas, gauche) dont chacune lance un Appel, le Rappel totémique, le favori
-- d'un élément, ou rien. Une rangée de plus à droite de l'aperçu (les rangées
-- d'une ligne passent à 27 de haut, leur précision sur la même ligne) et,
-- au-dessus des colonnes, une liste par place (les lignes de totems passent
-- à 22) : la page tient toujours sans défiler.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end
local L = ns.L
local Theme = ns.Theme

local FR = {
	OPT_FAM_CLASS              = "Ma classe",
	OPT_FAM_CLASS_SUB          = "Chamane : totems",
	OPT_TAB_WHEEL              = "Roue des totems",
	OPT_TAB_WHEEL_SUB          = "Tiens la touche, vise, relâche : geste court pour le favori, geste long pour choisir.",
	OPT_SHAMAN_WHEEL           = "Roue des totems",
	OPT_SHAMAN_WHEEL_KEY       = "Touche de la roue",
	OPT_SHAMAN_WHEEL_KEY_DESC  = "Aussi dans Raccourcis du jeu, section Ready2Quest",
	OPT_SHAMAN_WHEEL_CHANGE    = "Changer",
	OPT_SHAMAN_WHEEL_CLEAR     = "Retirer",
	OPT_SHAMAN_WHEEL_PRESS     = "Appuie sur une touche (Échap : annuler)",
	OPT_SHAMAN_WHEEL_TAKEN     = "%s sert à : %s. Rappuie pour remplacer.",
	OPT_SHAMAN_WHEEL_NOKEY     = "aucune",
	OPT_SHAMAN_WHEEL_CURSOR    = "Ouvrir la roue sous le curseur",
	OPT_SHAMAN_WHEEL_CURSOR_DESC = "Sinon au centre de l'écran",
	OPT_SHAMAN_WHEEL_SCALE     = "Taille de la roue",
	OPT_SHAMAN_WHEEL_CENTER    = "Relâcher au centre",
	OPT_SHAMAN_WHEEL_CENTER_NONE = "Rien (annuler)",
	OPT_SHAMAN_WHEEL_FAR       = "Annuler en s'éloignant de la roue",
	OPT_SHAMAN_WHEEL_FAR_NEVER = "Jamais",
	OPT_SHAMAN_WHEEL_FAR_NEAR  = "Tout près du bord",
	OPT_SHAMAN_WHEEL_FAR_MID   = "Un peu loin",
	OPT_SHAMAN_WHEEL_FAR_FAR   = "Loin",
	OPT_SHAMAN_WHEEL_AUTOADD   = "Ajouter seul les nouveaux totems",
	OPT_SHAMAN_WHEEL_AUTOADD_DESC = "Dès qu'il est appris",
	OPT_SHAMAN_WHEEL_INWHEEL   = "Dans la roue",
	OPT_SHAMAN_WHEEL_INWHEEL_DESC = "Case : dans la roue (geste long). Rond : le favori (geste court).",
	OPT_SHAMAN_WHEEL_LEVEL     = "niv. %d",
	OPT_SHAMAN_WHEEL_MISSING   = "%s manquant : quête au niveau %d",
	OPT_SHAMAN_WHEEL_NARROW    = "Plus de quatre : cibles étroites.",
	OPT_SHAMAN_WHEEL_INNER     = "Couronne du milieu",
	OPT_SHAMAN_WHEEL_INNER_DESC = "Geste court",
	OPT_SHAMAN_WHEEL_INNER_FAV = "Un favori par élément",
	OPT_SHAMAN_WHEEL_INNER_QUICK = "Mes raccourcis",
	OPT_SHAMAN_WHEEL_QUICK_NONE = "Rien",
	OPT_SHAMAN_WHEEL_QUICK_FAV = "Favori : %s",
	OPT_SHAMAN_WHEEL_QUICK_OFF = "Geste court : le favori de l'élément visé (le rond de sa colonne).",
}
local EN = {
	OPT_FAM_CLASS              = "My class",
	OPT_FAM_CLASS_SUB          = "Shaman: totems",
	OPT_TAB_WHEEL              = "Totem wheel",
	OPT_TAB_WHEEL_SUB          = "Hold the key, aim, release: short move for the favourite, long move to choose.",
	OPT_SHAMAN_WHEEL           = "Totem wheel",
	OPT_SHAMAN_WHEEL_KEY       = "Wheel key",
	OPT_SHAMAN_WHEEL_KEY_DESC  = "Also in the game's Key Bindings, Ready2Quest section",
	OPT_SHAMAN_WHEEL_CHANGE    = "Change",
	OPT_SHAMAN_WHEEL_CLEAR     = "Remove",
	OPT_SHAMAN_WHEEL_PRESS     = "Press a key (Escape: cancel)",
	OPT_SHAMAN_WHEEL_TAKEN     = "%s is used for: %s. Press it again to replace.",
	OPT_SHAMAN_WHEEL_NOKEY     = "none",
	OPT_SHAMAN_WHEEL_CURSOR    = "Open the wheel at the cursor",
	OPT_SHAMAN_WHEEL_CURSOR_DESC = "Otherwise in the middle of the screen",
	OPT_SHAMAN_WHEEL_SCALE     = "Wheel size",
	OPT_SHAMAN_WHEEL_CENTER    = "Releasing at the centre",
	OPT_SHAMAN_WHEEL_CENTER_NONE = "Nothing (cancel)",
	OPT_SHAMAN_WHEEL_FAR       = "Cancel by moving away from the wheel",
	OPT_SHAMAN_WHEEL_FAR_NEVER = "Never",
	OPT_SHAMAN_WHEEL_FAR_NEAR  = "Just past the edge",
	OPT_SHAMAN_WHEEL_FAR_MID   = "A bit far",
	OPT_SHAMAN_WHEEL_FAR_FAR   = "Far",
	OPT_SHAMAN_WHEEL_AUTOADD   = "Add new totems by itself",
	OPT_SHAMAN_WHEEL_AUTOADD_DESC = "As soon as it is learned",
	OPT_SHAMAN_WHEEL_INWHEEL   = "In the wheel",
	OPT_SHAMAN_WHEEL_INWHEEL_DESC = "Box: in the wheel (long move). Dot: the favourite (short move).",
	OPT_SHAMAN_WHEEL_LEVEL     = "lvl %d",
	OPT_SHAMAN_WHEEL_MISSING   = "%s missing: quest at level %d",
	OPT_SHAMAN_WHEEL_NARROW    = "More than four: narrow targets.",
	OPT_SHAMAN_WHEEL_INNER     = "Middle ring",
	OPT_SHAMAN_WHEEL_INNER_DESC = "Short move",
	OPT_SHAMAN_WHEEL_INNER_FAV = "One favourite per element",
	OPT_SHAMAN_WHEEL_INNER_QUICK = "My shortcuts",
	OPT_SHAMAN_WHEEL_QUICK_NONE = "Nothing",
	OPT_SHAMAN_WHEEL_QUICK_FAV = "Favourite: %s",
	OPT_SHAMAN_WHEEL_QUICK_OFF = "Short move: the favourite of the element you aim at (the dot in its column).",
}
ns.RegisterStrings(FR, EN)

local ELEMENT_LABEL = { earth = "ELEMENT_EARTH", fire = "ELEMENT_FIRE", water = "ELEMENT_WATER", air = "ELEMENT_AIR" }
local RADIO = "Interface\\Buttons\\UI-RadioButton"

-- montrer / cacher (sans SetShown, absent de certaines régions simulées)
local function Shown(region, on)
	if on then region:Show() else region:Hide() end
end

local function Plain(value)
	if ns.Plain then return ns.Plain(value) end
	return value
end
local function Call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end
local function InCombat() return Plain(Call(rawget(_G, "InCombatLockdown"))) == true end

-- La famille de la colonne
function ns:ClassFamily()
	return {
		id = "classe", title = "OPT_FAM_CLASS", sub = "OPT_FAM_CLASS_SUB", icon = "Interface\\Icons\\Spell_Nature_BloodLust",
		power = "shamanWheel", powerLabel = "OPT_SHAMAN_WHEEL", aliases = { "roue", "wheel", "totems" },
		tabs = {
			{ id = "roue", label = "OPT_TAB_WHEEL", phrase = "OPT_TAB_WHEEL_SUB",
				build = function(owner, page, width) return owner:ShamanWheelOptionsBlock(page, width) end },
		},
	}
end

-- ---------------------------------------------------------------------------
-- Le contenu, réglé depuis la page
-- ---------------------------------------------------------------------------
-- Coche ou décoche un totem ; le favori suit (premier coché de l'ordre d'utilité)
function ns:ShamanWheelToggle(element, key, fav)
	local cfg = self:ShamanWheelConfig()
	cfg.on[element] = cfg.on[element] or {}
	local on = cfg.on[element]
	if fav then
		on[key] = true
		cfg.fav[element] = key
	elseif on[key] then
		on[key] = nil
		if cfg.fav[element] == key then cfg.fav[element] = nil end
	else
		on[key] = true
	end
	if not cfg.fav[element] then
		for _, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
			if on[totem.key] then cfg.fav[element] = totem.key; break end
		end
	end
	return self:ShamanWheelApply()
end

-- 2.2.0 bêta 8 : la couronne du milieu. "quick" : mes raccourcis ; sinon un
-- favori par élément. Au premier passage : en haut l'Appel des éléments, en
-- bas le Rappel totémique (s'ils sont appris), à droite le favori du Feu, à
-- gauche celui de l'Air (à défaut de l'Eau) : ils gardent leur côté. Ensuite
-- plus rien ne change sans le joueur.
function ns:ShamanWheelSetInner(mode)
	local cfg = self:ShamanWheelConfig()
	cfg.inner = mode == "quick" and "quick" or nil
	if cfg.inner and type(cfg.quick) ~= "table" then
		local has = {}
		for _, sector in ipairs(self:ShamanWheelContent()) do has[sector.element] = true end
		local recall = self:ShamanKnows(ns.SHAMAN_RECALL.spell)
		cfg.quick = {
			self:ShamanKnows(ns.SHAMAN_CALLS.call1.spell) and "call1" or "fav:earth",
			"fav:fire",
			recall and "recall" or "fav:water",
			has.air and "fav:air" or (recall and "fav:water" or "none"),
		}
	end
	return self:ShamanWheelApply()
end

-- Ce que lance une place (1 haut, 2 droite, 3 bas, 4 gauche)
function ns:ShamanWheelSetQuick(index, value)
	local valid = false
	for _, choice in ipairs(ns.SHAMAN_QUICK_CHOICES) do valid = valid or choice == value end
	if not valid or type(index) ~= "number" or index < 1 or index > 4 then return false end
	local cfg = self:ShamanWheelConfig()
	if type(cfg.quick) ~= "table" then cfg.quick = { "none", "none", "none", "none" } end
	cfg.quick[index] = value
	return self:ShamanWheelApply()
end

-- Les choix d'une place : un sort pas encore appris, ou le favori d'un
-- élément sans totem dans la roue, est grisé avec son niveau
local QUICK_LABEL = { call1 = "SHAMAN_WHEEL_CALL", call2 = "SHAMAN_WHEEL_CALL2", call3 = "SHAMAN_WHEEL_CALL3", recall = "SHAMAN_WHEEL_RECALL" }
function ns:ShamanWheelQuickChoices(sectors)
	local has = {}
	for _, sector in ipairs(sectors or {}) do has[sector.element] = true end
	local options = {}
	for _, value in ipairs(ns.SHAMAN_QUICK_CHOICES) do
		local entry = { value = value }
		local spec = ns.SHAMAN_CALLS[value] or (value == "recall" and ns.SHAMAN_RECALL) or nil
		if value == "none" then
			entry.label = L.OPT_SHAMAN_WHEEL_QUICK_NONE
		elseif spec then
			entry.label = self:ShamanSpellName(spec.spell) or L[QUICK_LABEL[value]]
			if not self:ShamanKnows(spec.spell) then
				entry.disabled, entry.hint = true, self:F("OPT_SHAMAN_WHEEL_LEVEL", spec.level)
			end
		else
			local element = value:sub(5)
			entry.label = self:F("OPT_SHAMAN_WHEEL_QUICK_FAV", L[ELEMENT_LABEL[element]])
			if not has[element] then
				entry.disabled, entry.hint = true, self:F("OPT_SHAMAN_WHEEL_LEVEL", ns.SHAMAN_TOTEM_ITEMS[element].level)
			end
		end
		options[#options + 1] = entry
	end
	return options
end

-- Pose le contenu sur les cadres sécurisés ; en combat : à la fin du combat
function ns:ShamanWheelApply()
	local done = self.ShamanWheelRefresh and self:ShamanWheelRefresh()
	if not done and InCombat() then self:Print(L.SHAMAN_WHEEL_LATER) end
	if self.shamanWheelBlock then self:ShamanWheelOptionsPaint() end
	return done
end

-- ---------------------------------------------------------------------------
-- La touche : Changer (la touche suivante ; déjà prise : rappuyer pour
-- remplacer ; Échap : annuler), Retirer ; jamais en combat
-- ---------------------------------------------------------------------------
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true }

function ns:ShamanWheelKeyText()
	local key = self.ShamanWheelKey and self.ShamanWheelKey()
	if type(key) ~= "string" or key == "" then return L.OPT_SHAMAN_WHEEL_NOKEY end
	local text = Plain(Call(rawget(_G, "GetBindingText"), key))
	return type(text) == "string" and text ~= "" and text or key
end

local function SaveBindings()
	local set = Plain(Call(rawget(_G, "GetCurrentBindingSet"))) or 2
	Call(rawget(_G, "SaveBindings"), set)
end

function ns:ShamanWheelBind(combo)
	if InCombat() then self:Print(L.SHAMAN_WHEEL_LATER); return false end
	local action = ns.SHAMAN_WHEEL_BINDING
	for _, old in ipairs({ Call(rawget(_G, "GetBindingKey"), action) }) do
		if type(old) == "string" and old ~= combo then Call(rawget(_G, "SetBinding"), old, nil) end
	end
	if combo and Call(rawget(_G, "SetBinding"), combo, action) == false then return false end
	SaveBindings()
	return true
end

function ns:ShamanWheelUnbind()
	if InCombat() then self:Print(L.SHAMAN_WHEEL_LATER); return false end
	for _, old in ipairs({ Call(rawget(_G, "GetBindingKey"), ns.SHAMAN_WHEEL_BINDING) }) do
		if type(old) == "string" then Call(rawget(_G, "SetBinding"), old, nil) end
	end
	SaveBindings()
	return true
end

-- Une touche pressée pendant l'attente : "wait", "cancel", "taken", true
function ns:ShamanWheelCaptureKey(state, key)
	if type(key) ~= "string" then return nil end
	if MODIFIERS[key] then return "wait" end
	if key == "ESCAPE" then return "cancel" end
	local combo = (Call(rawget(_G, "IsAltKeyDown")) and "ALT-" or "") .. (Call(rawget(_G, "IsControlKeyDown")) and "CTRL-" or "")
		.. (Call(rawget(_G, "IsShiftKeyDown")) and "SHIFT-" or "") .. key
	local current = Plain(Call(rawget(_G, "GetBindingAction"), combo))
	if type(current) == "string" and current ~= "" and current ~= ns.SHAMAN_WHEEL_BINDING and state.pending ~= combo then
		state.pending = combo
		local name = rawget(_G, "BINDING_NAME_" .. current)
		state.message = self:F("OPT_SHAMAN_WHEEL_TAKEN", combo, type(name) == "string" and name or current)
		return "taken"
	end
	state.pending, state.message = nil, nil
	return self:ShamanWheelBind(combo) and true or false
end

-- ---------------------------------------------------------------------------
-- Le bloc de la page
-- ---------------------------------------------------------------------------
-- bêta 8 : sept rangées à droite de l'aperçu (la touche à 32, sa précision
-- dessous ; les six autres à 27, leur précision sur la même ligne), une bande
-- de quatre listes (STRIP_H) au-dessus des colonnes, des lignes de totems à 22.
-- Le tout fait 458 de haut, le plus qu'un bloc puisse faire sans ascenseur :
-- la vue des réglages offre 466 et le socle compte 8 sous un bloc (Options.lua ;
-- au-delà de 467, le bloc entier serait même masqué).
local TOP_H, ROW_H, ROW_SM, ROW_GAP, LINE_H, STRIP_H, NOTE_H = 214, 32, 27, 3, 22, 24, 28
local PREVIEW = 214

-- `height` (ROW_H à défaut) ; `inline` : la précision à droite du libellé, sur sa ligne
local function Row(parent, y, x, width, label, desc, height, inline)
	height = height or ROW_H
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(width, height)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	row.bg = Theme.Solid(row, "BACKGROUND", Theme.ROW, 1)
	row.bg:SetAllPoints()
	row.label = Theme.Text(row, Theme.F_LABEL, Theme.LABEL)
	row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 10, (desc and not inline) and -4 or -(math.floor((height - 14) / 2) + 2))
	row.label:SetText(L[label])
	if desc then
		row.desc = Theme.Text(row, Theme.F_SMALL, Theme.MUTED)
		if inline then
			row.desc:SetPoint("LEFT", row.label, "RIGHT", 8, 0)
		else
			row.desc:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -2)
		end
		row.desc:SetText(L[desc])
	end
	return row
end

function ns:ShamanWheelOptionsBlock(page, width)
	local block = CreateFrame("Frame", nil, page)
	local w = ns.SHAMAN_WHEEL
	local db = self:DB()
	-- l'aperçu, survolé à la souris
	local preview = CreateFrame("Frame", nil, block)
	preview:SetSize(PREVIEW, TOP_H)
	preview:SetPoint("TOPLEFT", block, "TOPLEFT", 0, 0)
	preview.bg = Theme.Solid(preview, "BACKGROUND", Theme.NAV, 1)
	preview.bg:SetAllPoints()
	preview.canvas = self:ShamanWheelCanvas(preview)
	preview.canvas:SetPoint("CENTER", preview, "CENTER", 0, 0)
	preview:SetScript("OnUpdate", function(frame)
		-- bêta 8 : la liste d'une place survolée : sa place s'allume dans l'aperçu
		if frame.hold and frame.attrs then
			ns:ShamanWheelFocus(frame.canvas, frame.hold, true)
			frame.canvas.plate:ClearAllPoints()
			frame.canvas.plate:SetPoint("BOTTOM", frame, "BOTTOM", 0, 2)
			return
		end
		if not (frame:IsMouseOver() and frame.attrs) then
			if frame.canvas.current then ns:ShamanWheelFocus(frame.canvas, nil) end
			return
		end
		local cx, cy = GetCursorPosition()
		local s = frame.canvas:GetEffectiveScale()
		local px, py = frame.canvas:GetCenter()
		if not (cx and px) then return end
		local part, zone = ns:ShamanWheelPartAt(cx / s - px, cy / s - py, frame.attrs)
		zone = zone or nil
		if zone ~= frame.canvas.cancelZone then frame.canvas.current = "?" end
		frame.canvas.cancelZone = zone
		ns:ShamanWheelFocus(frame.canvas, part, true)
		frame.canvas.plate:ClearAllPoints()
		frame.canvas.plate:SetPoint("BOTTOM", frame, "BOTTOM", 0, 2)
	end)
	block.preview = preview

	-- les réglages, à droite de l'aperçu
	local rx = PREVIEW + 12
	local rw = width - rx
	local y = 0
	local keyRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_KEY", "OPT_SHAMAN_WHEEL_KEY_DESC")
	keyRow.clear = Theme.CreateButton(keyRow, "auto", "sm", L.OPT_SHAMAN_WHEEL_CLEAR, function()
		ns:ShamanWheelUnbind()
		ns:ShamanWheelOptionsPaint()
	end)
	keyRow.clear:SetPoint("RIGHT", keyRow, "RIGHT", -8, 0)
	keyRow.change = Theme.CreateButton(keyRow, "auto", "sm", L.OPT_SHAMAN_WHEEL_CHANGE, function()
		if InCombat() then ns:Print(L.SHAMAN_WHEEL_LATER); return end
		block.capture = { message = L.OPT_SHAMAN_WHEEL_PRESS }
		if block.EnableKeyboard then pcall(block.EnableKeyboard, block, true) end
		if block.SetPropagateKeyboardInput then pcall(block.SetPropagateKeyboardInput, block, false) end
		ns:ShamanWheelOptionsPaint()
	end, "primary")
	keyRow.change:SetPoint("RIGHT", keyRow.clear, "LEFT", -6, 0)
	keyRow.key = Theme.Text(keyRow, Theme.F_LABEL, Theme.GOLD_LIGHT)
	keyRow.key:SetPoint("RIGHT", keyRow.change, "LEFT", -10, 0)
	keyRow.key:SetJustifyH("RIGHT")
	block:SetScript("OnKeyDown", function(frame, key)
		if not frame.capture then return end
		local result = ns:ShamanWheelCaptureKey(frame.capture, key)
		if result == "wait" then return end
		if result ~= "taken" then
			frame.capture = nil
			if frame.EnableKeyboard then pcall(frame.EnableKeyboard, frame, false) end
		end
		ns:ShamanWheelOptionsPaint()
	end)
	block.keyRow = keyRow
	y = y + ROW_H + ROW_GAP

	local cursorRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_CURSOR", "OPT_SHAMAN_WHEEL_CURSOR_DESC", ROW_SM, true)
	cursorRow.toggle = Theme.CreateToggle(cursorRow, nil, nil, "Button")
	cursorRow.toggle:SetPoint("RIGHT", cursorRow, "RIGHT", -10, 0)
	cursorRow.toggle:SetScript("OnClick", function()
		db.shamanWheelAtCursor = db.shamanWheelAtCursor == false
		ns:ShamanWheelApply()
	end)
	block.cursorRow = cursorRow
	y = y + ROW_SM + ROW_GAP

	local sizeRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_SCALE", nil, ROW_SM)
	sizeRow.slider = Theme.CreateSlider(sizeRow, 150, 70, 150, 10, function(value)
		db.shamanWheelScale = value
		ns:ShamanWheelApply()
	end)
	sizeRow.slider:SetPoint("RIGHT", sizeRow, "RIGHT", -10, 0)
	if sizeRow.slider.FormatValue then
		function sizeRow.slider:FormatValue(value) return tostring(value) .. " %" end
	end
	block.sizeRow = sizeRow
	y = y + ROW_SM + ROW_GAP

	-- 2.2.0 bêta 8 : la couronne du milieu : un favori par élément, ou mes raccourcis
	local innerRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_INNER", "OPT_SHAMAN_WHEEL_INNER_DESC", ROW_SM, true)
	innerRow.dropdown = Theme.CreateDropdown(innerRow, 170, function(value) ns:ShamanWheelSetInner(value) end)
	innerRow.dropdown:SetPoint("RIGHT", innerRow, "RIGHT", -10, 0)
	block.innerRow = innerRow
	y = y + ROW_SM + ROW_GAP

	local centerRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_CENTER", nil, ROW_SM)
	centerRow.dropdown = Theme.CreateDropdown(centerRow, 170, function(value)
		db.shamanWheelCenter = value
		ns:ShamanWheelApply()
	end)
	centerRow.dropdown:SetPoint("RIGHT", centerRow, "RIGHT", -10, 0)
	block.centerRow = centerRow
	y = y + ROW_SM + ROW_GAP

	-- 2.2.0 bêta 6 : relâcher loin de la roue annule (distance au-delà du bord)
	local farRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_FAR", nil, ROW_SM)
	farRow.dropdown = Theme.CreateDropdown(farRow, 170, function(value)
		db.shamanWheelFar = value
		ns:ShamanWheelApply()
	end)
	farRow.dropdown:SetPoint("RIGHT", farRow, "RIGHT", -10, 0)
	block.farRow = farRow
	y = y + ROW_SM + ROW_GAP

	local autoRow = Row(block, y, rx, rw, "OPT_SHAMAN_WHEEL_AUTOADD", "OPT_SHAMAN_WHEEL_AUTOADD_DESC", ROW_SM, true)
	autoRow.toggle = Theme.CreateToggle(autoRow, nil, nil, "Button")
	autoRow.toggle:SetPoint("RIGHT", autoRow, "RIGHT", -10, 0)
	autoRow.toggle:SetScript("OnClick", function()
		db.shamanWheelAutoAdd = db.shamanWheelAutoAdd == false
		ns:ShamanWheelOptionsPaint()
	end)
	block.autoRow = autoRow

	-- bêta 8 : les quatre places des raccourcis, une liste par place, alignées sur
	-- les colonnes (haut, droite, bas, gauche : le côté doré du repère le dit, et
	-- survoler une liste allume sa place dans l'aperçu). En mode « un favori par
	-- élément » : une phrase à la place.
	local colW = math.floor((width - 3 * 8) / 4)
	local top = TOP_H + 6
	block.strip = CreateFrame("Frame", nil, block)
	block.strip:SetSize(width, STRIP_H)
	block.strip:SetPoint("TOPLEFT", block, "TOPLEFT", 0, -top)
	block.stripNote = Theme.Text(block.strip, Theme.F_SMALL, Theme.MUTED)
	block.stripNote:SetPoint("LEFT", block.strip, "LEFT", 2, 0)
	block.stripNote:SetText(L.OPT_SHAMAN_WHEEL_QUICK_OFF)
	block.slots = {}
	for i = 1, 4 do
		local cell = CreateFrame("Frame", nil, block.strip)
		cell:SetSize(colW, STRIP_H)
		cell:SetPoint("TOPLEFT", block.strip, "TOPLEFT", (i - 1) * (colW + 8), 0)
		cell.mark = CreateFrame("Frame", nil, cell)
		cell.mark:SetSize(13, 13)
		cell.mark:SetPoint("LEFT", cell, "LEFT", 2, 0)
		cell.mark.edge = Theme.Solid(cell.mark, "BACKGROUND", Theme.EDGE, 1)
		cell.mark.edge:SetAllPoints()
		cell.mark.inner = Theme.Solid(cell.mark, "BORDER", Theme.FIELD, 1)
		cell.mark.inner:SetPoint("TOPLEFT", 1, -1)
		cell.mark.inner:SetPoint("BOTTOMRIGHT", -1, 1)
		cell.mark.side = Theme.Solid(cell.mark, "ARTWORK", Theme.GOLD, 1)
		if i == 1 or i == 3 then
			cell.mark.side:SetPoint(i == 1 and "TOPLEFT" or "BOTTOMLEFT", 1, i == 1 and -1 or 1)
			cell.mark.side:SetPoint(i == 1 and "TOPRIGHT" or "BOTTOMRIGHT", -1, i == 1 and -1 or 1)
			cell.mark.side:SetHeight(4)
		else
			cell.mark.side:SetPoint(i == 2 and "TOPRIGHT" or "TOPLEFT", i == 2 and -1 or 1, -1)
			cell.mark.side:SetPoint(i == 2 and "BOTTOMRIGHT" or "BOTTOMLEFT", i == 2 and -1 or 1, 1)
			cell.mark.side:SetWidth(4)
		end
		cell.dropdown = Theme.CreateDropdown(cell, colW - 21, function(value) ns:ShamanWheelSetQuick(i, value) end,
			{ listWidth = math.max(colW - 21, 200) })
		cell.dropdown:SetPoint("LEFT", cell.mark, "RIGHT", 6, 0)
		if cell.dropdown.HookScript then
			cell.dropdown:HookScript("OnEnter", function() preview.hold = "quick" .. i end)
			cell.dropdown:HookScript("OnLeave", function() if preview.hold == "quick" .. i then preview.hold = nil end end)
		end
		block.slots[i] = cell
	end
	-- dans la roue : une colonne par élément
	top = top + STRIP_H + 6
	block.section = Theme.CreateSection(block, L.OPT_SHAMAN_WHEEL_INWHEEL, L.OPT_SHAMAN_WHEEL_INWHEEL_DESC)
	block.section:SetPoint("TOPLEFT", block, "TOPLEFT", 0, -top)
	if block.section.SetWidth then block.section:SetWidth(width) end
	top = top + 24
	block.columns = {}
	for index, element in ipairs(ns.SHAMAN_ELEMENTS) do
		local col = CreateFrame("Frame", nil, block)
		col:SetSize(colW, 1)
		col:SetPoint("TOPLEFT", block, "TOPLEFT", (index - 1) * (colW + 8), -top)
		col.element = element
		col.bg = Theme.Solid(col, "BACKGROUND", Theme.ROW, 1)
		col.bg:SetAllPoints()
		local tone = Theme.ELEMENT and Theme.ELEMENT[element] or Theme.TEXT
		col.topline = Theme.Solid(col, "BORDER", tone, 1)
		col.topline:SetPoint("TOPLEFT")
		col.topline:SetPoint("TOPRIGHT")
		col.topline:SetHeight(2)
		col.title = Theme.Text(col, Theme.F_LABEL, tone)
		col.title:SetPoint("TOPLEFT", col, "TOPLEFT", 8, -7)
		col.title:SetText(L[ELEMENT_LABEL[element]])
		col.count = Theme.Text(col, Theme.F_SMALL, Theme.MUTED)
		col.count:SetPoint("TOPRIGHT", col, "TOPRIGHT", -8, -8)
		col.rows = {}
		for n, totem in ipairs(ns.SHAMAN_TOTEMS[element]) do
			local row = CreateFrame("Button", nil, col)
			row:SetSize(colW, LINE_H)
			row:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -(24 + (n - 1) * LINE_H))
			if n % 2 == 1 then
				row.bg = Theme.Solid(row, "BACKGROUND", Theme.ROW_ALT, 1)
				row.bg:SetAllPoints()
			end
			row.box = CreateFrame("Button", nil, row)
			row.box:SetSize(13, 13)
			row.box:SetPoint("LEFT", row, "LEFT", 8, 0)
			row.box.edge = Theme.Solid(row.box, "BACKGROUND", Theme.EDGE, 1)
			row.box.edge:SetAllPoints()
			row.box.inner = Theme.Solid(row.box, "BORDER", Theme.FIELD, 1)
			row.box.inner:SetPoint("TOPLEFT", 1, -1)
			row.box.inner:SetPoint("BOTTOMRIGHT", -1, 1)
			row.box.fill = Theme.Solid(row.box, "ARTWORK", Theme.GOLD, 1)
			row.box.fill:SetPoint("TOPLEFT", 3, -3)
			row.box.fill:SetPoint("BOTTOMRIGHT", -3, 3)
			row.box:SetScript("OnClick", function() ns:ShamanWheelToggle(element, totem.key) end)
			row.icon = row:CreateTexture(nil, "ARTWORK")
			row.icon:SetSize(18, 18)
			row.icon:SetPoint("LEFT", row.box, "RIGHT", 6, 0)
			row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			row.fav = CreateFrame("Button", nil, row)
			row.fav:SetSize(14, 14)
			row.fav:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.fav.tex = row.fav:CreateTexture(nil, "ARTWORK")
			row.fav.tex:SetAllPoints()
			row.fav.tex:SetTexture(RADIO)
			row.fav:SetScript("OnClick", function() ns:ShamanWheelToggle(element, totem.key, true) end)
			row.level = Theme.Text(row, Theme.F_SMALL, Theme.MUTED)
			row.level:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.name = Theme.Text(row, Theme.F_SMALL, Theme.TEXT)
			row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
			row.name:SetPoint("RIGHT", row, "RIGHT", -40, 0)
			row.name:SetJustifyH("LEFT")
			if row.name.SetWordWrap then row.name:SetWordWrap(false) end
			row:SetScript("OnClick", function()
				if row.known then ns:ShamanWheelToggle(element, totem.key) end
			end)
			row.totem = totem
			col.rows[n] = row
		end
		col.note = Theme.Text(col, Theme.F_SMALL, Theme.MUTED)
		col.note:SetPoint("TOPLEFT", col, "TOPLEFT", 8, -(24 + #ns.SHAMAN_TOTEMS[element] * LINE_H + 4))
		col.note:SetWidth(colW - 16)
		col.note:SetJustifyH("LEFT")
		block.columns[index] = col
	end
	-- hauteur : la plus longue colonne (six totems) et sa note
	local colH = 24 + 6 * LINE_H + NOTE_H
	for _, col in ipairs(block.columns) do col:SetHeight(colH) end
	block:SetSize(width, top + colH)
	block:SetScript("OnShow", function() ns:ShamanWheelOptionsPaint() end)
	self.shamanWheelBlock = block
	self:ShamanWheelOptionsPaint()
	return block
end

-- Met la page à jour (contenu, réglages, aperçu)
function ns:ShamanWheelOptionsPaint()
	local block = self.shamanWheelBlock
	if not block then return end
	local db = self:DB()
	local cfg = self:ShamanWheelConfig()
	local level = Plain(Call(rawget(_G, "UnitLevel"), "player")) or 1
	-- la touche
	local keyText = block.capture and (block.capture.message or L.OPT_SHAMAN_WHEEL_PRESS) or self:ShamanWheelKeyText()
	block.keyRow.key:SetText(keyText)
	block.cursorRow.toggle:SetChecked(db.shamanWheelAtCursor ~= false)
	block.autoRow.toggle:SetChecked(db.shamanWheelAutoAdd ~= false)
	block.sizeRow.slider:SetValue(tonumber(db.shamanWheelScale) or 100)
	-- le centre : rien, le Rappel totémique ou (bêta 8) l'Appel des éléments
	local options = { { value = "none", label = L.OPT_SHAMAN_WHEEL_CENTER_NONE } }
	for _, key in ipairs({ "recall", "call" }) do
		local spec = ns.SHAMAN_CENTER_SPELLS[key]
		local known = self:ShamanKnows(spec.spell)
		options[#options + 1] = { value = key,
			label = (self:ShamanSpellName(spec.spell) or (key == "call" and L.SHAMAN_WHEEL_CALL or L.SHAMAN_WHEEL_RECALL))
				.. (known and "" or (" (" .. self:F("OPT_SHAMAN_WHEEL_LEVEL", spec.level) .. ")")),
			disabled = not known }
	end
	block.centerRow.dropdown:SetOptions(options)
	block.centerRow.dropdown:SetValue(ns.SHAMAN_CENTER_SPELLS[db.shamanWheelCenter or "none"] and db.shamanWheelCenter or "none")
	block.farRow.dropdown:SetOptions({
		{ value = 0, label = L.OPT_SHAMAN_WHEEL_FAR_NEVER },
		{ value = 40, label = L.OPT_SHAMAN_WHEEL_FAR_NEAR },
		{ value = 100, label = L.OPT_SHAMAN_WHEEL_FAR_MID },
		{ value = 180, label = L.OPT_SHAMAN_WHEEL_FAR_FAR },
	})
	block.farRow.dropdown:SetValue(tonumber(db.shamanWheelFar) or 100)
	-- bêta 8 : la couronne du milieu et, en mode raccourcis, ce que lance chaque place
	local sectors = (db.shamanWheel ~= false) and self:ShamanWheelContent() or {}
	local quickMode = cfg.inner == "quick"
	block.innerRow.dropdown:SetOptions({ { value = "fav", label = L.OPT_SHAMAN_WHEEL_INNER_FAV },
		{ value = "quick", label = L.OPT_SHAMAN_WHEEL_INNER_QUICK } })
	block.innerRow.dropdown:SetValue(quickMode and "quick" or "fav")
	Shown(block.stripNote, not quickMode)
	local choices = self:ShamanWheelQuickChoices(sectors)
	for i, cell in ipairs(block.slots) do
		Shown(cell, quickMode)
		cell.dropdown:SetOptions(choices)
		cell.dropdown:SetValue(type(cfg.quick) == "table" and cfg.quick[i] or "none")
	end
	if not quickMode then block.preview.hold = nil end
	-- les colonnes
	for _, col in ipairs(block.columns) do
		local element = col.element
		local on = cfg.on[element] or {}
		local known, inWheel = 0, 0
		for _, row in ipairs(col.rows) do
			local rank = self:ShamanHighestRank(row.totem)
			local first = row.totem.ranks[1]
			row.known = rank ~= nil
			row.icon:SetTexture(self:ShamanSpellIcon(rank or first) or 134400)
			row.name:SetText(self:ShamanSpellName(rank or first) or row.totem.key)
			local active = row.known and on[row.totem.key] == true
			if row.known then known = known + 1 end
			if active then inWheel = inWheel + 1 end
			Shown(row.box, row.known)
			Shown(row.box.fill, active)
			Shown(row.fav, row.known)
			local fav = active and cfg.fav[element] == row.totem.key
			row.fav.tex:SetTexCoord(fav and 0.25 or 0, fav and 0.5 or 0.25, 0, 1)
			Shown(row.level, not row.known)
			row.level:SetText(self:F("OPT_SHAMAN_WHEEL_LEVEL", row.totem.level))
			row.icon:SetDesaturated(not row.known)
			row:SetAlpha(row.known and 1 or Theme.DIM_ALPHA)
		end
		col.count:SetText(inWheel .. " / " .. known)
		local note = ""
		local item = ns.SHAMAN_TOTEM_ITEMS[element]
		if known > 0 and self:ShamanHasTotemItem(element) == false then
			local name = ns.ItemInfo and Plain((ns.ItemInfo(item.item)))
			note = self:F("OPT_SHAMAN_WHEEL_MISSING", type(name) == "string" and name or L[ELEMENT_LABEL[element]], item.level)
		elseif inWheel > 4 then
			note = L.OPT_SHAMAN_WHEEL_NARROW
		end
		col.note:SetText(note)
	end
	-- l'aperçu : le contenu tel que la roue le montrera, réduit à la case
	local preview = block.preview
	local _, rOuter = self:ShamanWheelRadii(sectors)
	local scale = (PREVIEW / 2 - 4) / (rOuter + (ns.SHAMAN_WHEEL_RIM or 0))
	local attrs, _, quick = self:ShamanWheelAttributes(sectors, scale)
	self:ShamanWheelPaint(preview.canvas, sectors, scale, quick)
	preview.attrs = attrs
end

-- l'interrupteur de la famille (tête de la page) : la roue suit tout de suite
do
	local toggled = ns.OnModuleToggled
	function ns:OnModuleToggled(key, ...)
		if key == "shamanWheel" and self.ShamanWheelApply then self:ShamanWheelApply() end
		if toggled then return toggled(self, key, ...) end
	end
end

if ns.Mark then ns.Mark("ShamanOptions") end
