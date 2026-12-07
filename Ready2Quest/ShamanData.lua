-- ShamanData.lua -- Ready2Quest 2.2.0 : les totems du chamane sur Forever
--
-- Tirées des tables du client (build 1.60.1.70753 : SpellName, SpellLevels,
-- SpellEffect, SummonProperties, SpellTotems, SkillLineAbility ; voir
-- docs/r2q-chamane/DONNEES-CLIENT.md). Les noms viennent du jeu, par
-- identifiant : rien à traduire ici. 2.2.0 bêta 1 : écrites à la main d'après
-- l'annexe ; tools/gen_shaman.py les produira (lot R2).
--
-- Par élément, dans l'ordre d'utilité en quête et en donjon (PLAN.md 4.3) :
-- chaque totem donne le niveau de son premier rang, sa durée (s, rang le plus
-- haut ; Vague de mana : talent, compté au niveau 40) et ses rangs (sorts).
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
		{ key = "strength", level = 10, duration = 300, ranks = { 8075, 8160, 8161, 10442, 25361 } },        -- Force de la Terre (10)
		{ key = "stoneskin", level = 4, duration = 300, ranks = { 8071, 8154, 8155, 10406, 10407, 10408 } }, -- Peau de pierre (4)
		{ key = "earthbind", level = 6, duration = 45, ranks = { 2484 } },                                  -- Lien terrestre (6)
		{ key = "tremor", level = 18, duration = 300, ranks = { 8143 } },                                  -- Séisme (18)
		{ key = "stoneclaw", level = 8, duration = 15, ranks = { 5730, 6390, 6391, 6392, 10427, 10428 } },  -- Griffes de pierre (8)
	},
	fire = {
		{ key = "searing", level = 10, duration = 55, ranks = { 3599, 6363, 6364, 6365, 10437, 10438 } }, -- Incendiaire (10)
		{ key = "magma", level = 26, duration = 20, ranks = { 8190, 10585, 10586, 10587 } },            -- Magma (26)
		{ key = "flametongue", level = 28, duration = 300, ranks = { 8227, 8249, 10526, 16387 } },             -- Langue de feu (28)
		{ key = "frostres", level = 24, duration = 300, ranks = { 8181, 10478, 10479 } },                   -- Résistance au Givre (24)
	},
	water = {
		{ key = "manaspring", level = 26, duration = 300, ranks = { 5675, 10495, 10496, 10497 } },           -- Fontaine de mana (26)
		{ key = "healing", level = 20, duration = 300, ranks = { 5394, 6375, 6377, 10462, 10463 } },      -- Guérisseur (20)
		{ key = "poison", level = 22, duration = 300, ranks = { 8166 } },                                -- Purification du poison (22)
		{ key = "manatide", level = 40, duration = 13, ranks = { 16190, 17354, 17359, 1325256 } },        -- Vague de mana (talent)
		{ key = "disease", level = 38, duration = 300, ranks = { 8170 } },                                -- Purification des maladies (38)
		{ key = "fireres", level = 28, duration = 300, ranks = { 8184, 10537, 10538 } },                  -- Résistance au Feu (28)
	},
	air = {
		{ key = "windfury", level = 32, duration = 300, ranks = { 8512, 10613, 10614 } },                   -- Furie-des-vents (32)
		{ key = "graceair", level = 42, duration = 300, ranks = { 8835, 10627, 25359 } },                   -- Grâce aérienne (42)
		{ key = "grounding", level = 30, duration = 45, ranks = { 8177 } },                                 -- Glèbe (30)
		{ key = "natureres", level = 30, duration = 300, ranks = { 10595, 10600, 10601 } },                  -- Résistance à la Nature (30)
		{ key = "windwall", level = 36, duration = 300, ranks = { 15107, 15111, 15112 } },                  -- Mur des vents (36)
		{ key = "sentry", level = 34, duration = 300, ranks = { 6495 } },                                 -- Sentinelle (34)
	},
}

-- emplacements du client (GetTotemInfo) : Feu 1, Terre 2, Eau 3, Air 4
ns.SHAMAN_TOTEM_SLOTS = { fire = 1, earth = 2, water = 3, air = 4 }

-- Rappel totémique (niveau 20) : « relâcher au centre », au réglage
ns.SHAMAN_RECALL = { spell = 36936, level = 20 }
-- 2.2.0 bêta 8 : les sorts possibles au centre de la roue (réglage
-- shamanWheelCenter) ; l'Appel des éléments (niveau 20, 3 s d'incantation)
-- pose les totems choisis dans la barre de totems du jeu
ns.SHAMAN_CENTER_SPELLS = {
	recall = ns.SHAMAN_RECALL,
	call   = { spell = 66842, level = 20 },
}
-- 2.2.0 bêta 8 : les trois Appels (tables du client : 3 s d'incantation,
-- coupée par le mouvement, pas de coût propre ; chacun lance les quatre
-- boutons d'une page de la barre de totems du jeu), pour les raccourcis de la
-- couronne du milieu (réglage par personnage, ShamanWheel.lua)
ns.SHAMAN_CALLS = {
	call1 = { spell = 66842, level = 20, page = 1 },   -- Appel des éléments
	call2 = { spell = 66843, level = 30, page = 2 },   -- Appel des ancêtres
	call3 = { spell = 66844, level = 40, page = 3 },   -- Appel des esprits
}
-- ce qu'une place de raccourci peut lancer, dans l'ordre de la liste
ns.SHAMAN_QUICK_CHOICES = { "none", "call1", "call2", "call3", "recall", "fav:earth", "fav:fire", "fav:water", "fav:air" }

-- la roue (PLAN.md 4.2), en points d'interface à l'échelle 100 %
ns.SHAMAN_WHEEL = { dead = 30, inner = 86, outer = 152, margin = 12, icon = 34, favIcon = 38 }
-- bêta 8, raccourcis de la couronne du milieu : l'icône d'un Appel (plus petite, plus près du centre) et, en
-- petit sur un arc près de la limite des couronnes, les totems qu'il posera (un tous les `miniStep` degrés)
ns.SHAMAN_WHEEL.callIcon, ns.SHAMAN_WHEEL.callAt = 30, 50
ns.SHAMAN_WHEEL.mini, ns.SHAMAN_WHEEL.miniAt, ns.SHAMAN_WHEEL.miniStep = 13, 74, 11
