-- ShamanData.lua -- Ready2Quest 2.2.0 : les totems du chamane sur Forever
--
-- Tirées des tables du client (build 1.60.1.70753 : SpellName, SpellLevels,
-- SpellEffect, SummonProperties, SpellTotems, SkillLineAbility ; voir
-- docs/r2q-chamane/DONNEES-CLIENT.md). Les noms viennent du jeu, par
-- identifiant : rien à traduire ici. 2.2.0 bêta 1 : écrites à la main d'après
-- l'annexe ; tools/gen_shaman.py les produira (lot R2).
--
-- Par élément, dans l'ordre d'utilité en quête et en donjon (PLAN.md 4.3) :
-- chaque totem donne ses rangs (sort, niveau) du premier au dernier.
local ADDON, ns = ...
if select(2, UnitClass("player")) ~= "SHAMAN" and not ns.SHAMAN_TEST then return end

ns.SHAMAN_ELEMENTS = { "earth", "fire", "water", "air" }

-- objet-totem exigé dans les sacs (SpellTotems), niveau de la quête qui le donne
ns.SHAMAN_TOTEM_ITEMS = {
	earth = { item = 5175, level = 4 },
	fire  = { item = 5176, level = 10 },
	water = { item = 5177, level = 20 },
	air   = { item = 5178, level = 30 },
}

ns.SHAMAN_TOTEMS = {
	earth = {
		{ key = "strength",  ranks = { 8075, 8160, 8161, 10442, 25361 } },        -- Force de la Terre (10)
		{ key = "stoneskin", ranks = { 8071, 8154, 8155, 10406, 10407, 10408 } }, -- Peau de pierre (4)
		{ key = "earthbind", ranks = { 2484 } },                                  -- Lien terrestre (6)
		{ key = "tremor",    ranks = { 8143 } },                                  -- Séisme (18)
		{ key = "stoneclaw", ranks = { 5730, 6390, 6391, 6392, 10427, 10428 } },  -- Griffes de pierre (8)
	},
	fire = {
		{ key = "searing",     ranks = { 3599, 6363, 6364, 6365, 10437, 10438 } }, -- Incendiaire (10)
		{ key = "magma",       ranks = { 8190, 10585, 10586, 10587 } },            -- Magma (26)
		{ key = "flametongue", ranks = { 8227, 8249, 10526, 16387 } },             -- Langue de feu (28)
		{ key = "frostres",    ranks = { 8181, 10478, 10479 } },                   -- Résistance au Givre (24)
	},
	water = {
		{ key = "manaspring", ranks = { 5675, 10495, 10496, 10497 } },           -- Fontaine de mana (26)
		{ key = "healing",    ranks = { 5394, 6375, 6377, 10462, 10463 } },      -- Guérisseur (20)
		{ key = "poison",     ranks = { 8166 } },                                -- Purification du poison (22)
		{ key = "manatide",   ranks = { 16190, 17354, 17359, 1325256 } },        -- Vague de mana (talent)
		{ key = "disease",    ranks = { 8170 } },                                -- Purification des maladies (38)
		{ key = "fireres",    ranks = { 8184, 10537, 10538 } },                  -- Résistance au Feu (28)
	},
	air = {
		{ key = "windfury",  ranks = { 8512, 10613, 10614 } },                   -- Furie-des-vents (32)
		{ key = "graceair",  ranks = { 8835, 10627, 25359 } },                   -- Grâce aérienne (42)
		{ key = "grounding", ranks = { 8177 } },                                 -- Glèbe (30)
		{ key = "natureres", ranks = { 10595, 10600, 10601 } },                  -- Résistance à la Nature (30)
		{ key = "windwall",  ranks = { 15107, 15111, 15112 } },                  -- Mur des vents (36)
		{ key = "sentry",    ranks = { 6495 } },                                 -- Sentinelle (34)
	},
}

-- emplacements du client (GetTotemInfo) : Feu 1, Terre 2, Eau 3, Air 4
ns.SHAMAN_TOTEM_SLOTS = { fire = 1, earth = 2, water = 3, air = 4 }

-- la roue (PLAN.md 4.2), en points d'interface à l'échelle 100 %
ns.SHAMAN_WHEEL = { dead = 30, inner = 86, outer = 152, margin = 12, perElement = 3, icon = 34, favIcon = 38 }
