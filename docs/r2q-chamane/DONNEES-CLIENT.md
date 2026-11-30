# Chamane sur WoW Forever : données du client

Annexe de `PLAN.md`. Tables du client, build **1.60.1.70753**, lues sur wago.tools
(`https://wago.tools/db2/<Table>/csv?build=1.60.1.70753`, noms français avec `&locale=frFR`).
Tables croisées : SpellName, Spell, SpellLevels, SpellMisc, SpellDuration, SpellRange, SpellPower, SpellCooldowns,
SpellCategories, SpellEffect, SpellRadius, SpellReagents, SpellTotems, TotemCategory, SummonProperties,
SpellAuraOptions, SpellItemEnchantment, SkillLineAbility, ItemSparse, TraitTree/TraitNode/TraitDefinition.
Les tableaux sont produits par script (jointure des CSV), pas recopiés à la main. Seuls les sorts que le chamane
apprend vraiment sont listés (`SkillLineAbility.AcquireMethod` ≠ 3 ; 3 = « jamais appris », restes des runes de
Season of Discovery).

## 1. Totems

Emplacements du client : Feu = 1, Terre = 2, Eau = 3, Air = 4 (`SummonProperties.Slot`, constantes `FIRE_TOTEM_SLOT`…
de `Blizzard_FrameXMLBase/Constants.lua`). Tous les totems ont un temps de recharge global de **1 s** sauf mention.
Chaque sort exige l'objet-totem de son élément dans les sacs (`SpellTotems.RequiredTotemCategoryID`).
La colonne « Effet » cite les sorts liés du rang le plus haut (aura posée sur le groupe, impulsion, attaque) avec leur rayon.

| Élément | Totem (frFR) | Nom anglais | Rangs : sort@niveau | Durée | Mana (rang 1 → max) | Recharge | Effet (sorts liés) |
|---|---|---|---|---|---|---|---|
| Terre | Totem de Peau de pierre | Stoneskin Totem | `8071`@4, `8154`@14, `8155`@24, `10406`@34, `10407`@44, `10408`@54 | 5 min | 30 → 210 | — | aura de groupe `10405` (30 m) |
| Terre | Totem de lien terrestre | Earthbind Totem | `2484`@6 | 45 s | 6 % base | 15 s | ralentit `3600` (10 m) |
| Terre | Totem de Griffes de pierre | Stoneclaw Totem | `5730`@8, `6390`@18, `6391`@28, `6392`@38, `10427`@48, `10428`@58 | 15 s | 15 → 140 | 30 s | impulsion `10424` (8 m) |
| Terre | Totem de Force de la Terre | Strength of Earth Totem | `8075`@10, `8160`@24, `8161`@38, `10442`@52, `25361`@60 | 5 min | 25 → 275 | — | aura de groupe ou raid `25362` (30 m) |
| Terre | Totem de Séisme | Tremor Totem | `8143`@18 | 5 min | 60 | — | impulsion `8146` (30 m) |
| Feu | Totem incendiaire | Searing Totem | `3599`@10, `6363`@20, `6364`@30, `6365`@40, `10437`@50, `10438`@60 | 30 s → 55 s | 25 → 170 | — | attaque `10436` (portée 20 m) |
| Feu | Totem de résistance au Givre | Frost Resistance Totem | `8181`@24, `10478`@38, `10479`@54 | 5 min | 75 → 180 | — | aura de groupe ou raid `10477` (30 m) |
| Feu | Totem de Magma | Magma Totem | `8190`@26, `10585`@36, `10586`@46, `10587`@56 | 20 s | 230 → 650 | — | impulsion `10581` (8 m) ; toutes les 2 s |
| Feu | Totem Langue de feu | Flametongue Totem | `8227`@28, `8249`@38, `10526`@48, `16387`@58 | 5 min | 90 → 275 | — | aura de groupe ou raid `15036` (30 m) |
| Eau | Totem de Vague de mana (talent) | Mana Tide Totem | `16190`@1, `17354`@38, `17359`@48, `1325256`@58 | 13 s | 10 → 60 | 5 min | aura de groupe `1325257` (30 m, toutes les 3 s) |
| Eau | Totem guérisseur | Healing Stream Totem | `5394`@20, `6375`@30, `6377`@40, `10462`@50, `10463`@60 | 5 min | 40 → 80 | — | aura de groupe `10461` (30 m, toutes les 2 s) |
| Eau | Totem de Purification du poison | Poison Cleansing Totem | `8166`@22 | 5 min | 10 % base | — | impulsion `8168` (30 m) ; toutes les 5 s |
| Eau | Totem Fontaine de mana | Mana Spring Totem | `5675`@26, `10495`@36, `10496`@46, `10497`@56 | 5 min | 40 → 100 | — | aura de groupe `10494` (30 m, toutes les 2 s) |
| Eau | Totem de résistance au Feu | Fire Resistance Totem | `8184`@28, `10537`@42, `10538`@58 | 5 min | 75 → 180 | — | aura de groupe ou raid `10535` (30 m) |
| Eau | Totem de Purification des maladies | Disease Cleansing Totem | `8170`@38 | 5 min | 10 % base | — | impulsion `8171` (30 m) ; toutes les 5 s |
| Air | Totem de résistance à la Nature | Nature Resistance Totem | `10595`@30, `10600`@44, `10601`@60 | 5 min | 75 → 180 | — | aura de groupe ou raid `10599` (30 m) |
| Air | Totem de Glèbe | Grounding Totem | `8177`@30 | 45 s | 6 % base | 15 s | toutes les 10 s |
| Air | Totem Furie-des-vents | Windfury Totem | `8512`@32, `10613`@42, `10614`@52 | 5 min | 115 → 250 | — | aura de groupe ou raid `10612` (30 m) |
| Air | Totem Sentinelle | Sentry Totem | `6495`@34 | 5 min | 65 | — | — |
| Air | Totem de Mur des vents | Windwall Totem | `15107`@36, `15111`@46, `15112`@56 | 5 min | 115 → 225 | — | aura de groupe `15110` (30 m) |
| Air | Totem de Grâce aérienne | Grace of Air Totem | `8835`@42, `10627`@56, `25359`@60 | 5 min | 155 → 310 | — | aura de groupe ou raid `25360` (30 m) |

21 totems, 68 sorts. Absents de Forever par rapport à vanilla : Totem Nova de feu (remplacé par le sort Nova de feu),
Totem de Tranquillité de l'air (sort `25908` sans nom dans la table).

## 2. Sorts qui pilotent les totems (ajouts de Forever)

| Sort (frFR) | Nom anglais | Sort | Niveau | Incantation | Coût | Recharge | Ce qu'il fait |
|---|---|---|---|---|---|---|---|
| Appel des éléments | Call of the Elements | `66842` | 20 | 3 s | — | — | pose jusqu'à 4 totems choisis dans la barre de totems |
| Appel des ancêtres | Call of the Ancestors | `66843` | 30 | 3 s | — | — | idem, deuxième jeu de totems |
| Appel des esprits | Call of the Spirits | `66844` | 40 | 3 s | — | — | idem, troisième jeu de totems |
| Rappel totémique | Totemic Recall | `36936` | 20 | instantané | — | — | détruit les totems et rend 25 % du mana de chacun (`SpellEffect` valeur 25) |
| Projection totémique | Totemic Projection | `437009` | 22 | instantané | 25 % base | 1 min | déplace les totems actifs à l'endroit visé (portée 30 m) |
| Nova de feu | Fire Nova | `408341`@12, `408342`@22, `408343`@32, `408344`@42, `408345`@52 | 12 | instantané | 65 → 375 | 10 s | dégâts de Feu autour du totem de feu actif (rayon 10 m, sort `408428` au rang 5) |

## 3. Armes enchantées

Effet `360` (nouveau sur Forever) avec l'identifiant d'enchantement en `EffectMiscValue_0` ; `SpellItemEnchantment.Duration` =
**3600 s** pour tous les rangs, et les descriptions disent « Lasts for 60 minutes ».

| Arme (frFR) | Nom anglais | Rangs : sort@niveau → enchantement | Mana (rang 1 → max) | Icône |
|---|---|---|---|---|
| Arme Croque-roc | Rockbiter Weapon | `8017`@1 → 29, `8018`@8 → 6, `8019`@16 → 1, `10399`@24 → 503, `16314`@34 → 1663, `16315`@44 → 683, `16316`@54 → 1664 | 15 → 150 | 136086 |
| Arme Langue de feu | Flametongue Weapon | `8024`@10 → 5, `8027`@18 → 4, `8030`@26 → 3, `16339`@36 → 523, `16341`@46 → 1665, `16342`@56 → 1666 | 30 → 155 | 135814 |
| Arme de givre | Frostbrand Weapon | `8033`@20 → 2, `8038`@28 → 12, `10456`@38 → 524, `16355`@48 → 1667, `16356`@58 → 1668 | 60 → 160 | 135847 |
| Arme Furie-des-vents | Windfury Weapon | `8232`@30 → 283, `8235`@40 → 284, `10486`@50 → 525, `16362`@60 → 1669 | 90 → 165 | 136018 |

## 4. Boucliers

| Bouclier (frFR) | Nom anglais | Rangs : sort@niveau | Charges | Durée | Mana (rang 1 → max) | Origine |
|---|---|---|---|---|---|---|
| Bouclier de foudre | Lightning Shield | `324`@8, `325`@16, `905`@24, `945`@32, `8134`@40, `10431`@48, `10432`@56 | 3 | 10 min | 45 → 370 | maître de classe |
| Bouclier d’eau | Water Shield | `408510` | 3 | 10 min | — | talent Restauration (10 points) |

Bouclier de terre (`408514`) : `AcquireMethod` 3 et absent de l'arbre de talents, donc pas sur Forever.

## 5. Horions (dégâts, pour une icône « le horion tue »)

Recharge commune de 6 s (catégorie 19), portée 20 m, instantanés. Dégâts = base + points par niveau × (niveaux au-dessus
du niveau du rang, plafonnés au niveau maximum du rang), variance en ± autour de la base, + coefficient × puissance des sorts.

| Horion (frFR) | Rang | Sort | Niveau (max) | Mana | Base | + par niveau | Variance | Coefficient |
|---|---|---|---|---|---|---|---|---|
| Horion de terre | 1 | `8042` | 4 (9) | 30 | 18 | 0.5 | 0.111 | 0.386 |
| Horion de terre | 2 | `8044` | 8 (13) | 50 | 33 | 0.7 | 0.061 | 0.386 |
| Horion de terre | 3 | `8045` | 14 (19) | 85 | 49 | 0.9 | 0.065 | 0.386 |
| Horion de terre | 4 | `8046` | 24 (29) | 145 | 81 | 1.1 | 0.065 | 0.386 |
| Horion de terre | 5 | `10412` | 36 (41) | 240 | 132 | 1.3 | 0.06 | 0.386 |
| Horion de terre | 6 | `10413` | 48 (53) | 345 | 205 | 1.6 | 0.059 | 0.386 |
| Horion de terre | 7 | `10414` | 60 (65) | 450 | 301 | 1.9 | 0.053 | 0.386 |
| Horion de flammes | 1 | `8050` | 10 (15) | 55 | 20 | 0.8 | 0 | 0.214 |
| Horion de flammes | 2 | `8052` | 18 (23) | 95 | 33 | 1 | 0 | 0.214 |
| Horion de flammes | 3 | `8053` | 28 (33) | 160 | 43 | 1.2 | 0 | 0.214 |
| Horion de flammes | 4 | `10447` | 40 (45) | 250 | 82 | 1.4 | 0 | 0.214 |
| Horion de flammes | 5 | `10448` | 52 (57) | 345 | 128 | 1.7 | 0 | 0.214 |
| Horion de flammes | 6 | `29228` | 60 (67) | 410 | 166 | 2.1 | 0 | 0.214 |
| Horion de givre | 1 | `8056` | 20 (25) | 115 | 66 | 0.9 | 0.065 | 0.386 |
| Horion de givre | 2 | `8058` | 34 (39) | 225 | 124 | 1.3 | 0.066 | 0.386 |
| Horion de givre | 3 | `10472` | 46 (51) | 325 | 188 | 1.5 | 0.058 | 0.386 |
| Horion de givre | 4 | `10473` | 58 (63) | 430 | 283 | 1.8 | 0.056 | 0.386 |

## 6. Autres sorts utiles au plan

| Sort (frFR) | Nom anglais | Rangs : sort@niveau | Incantation | Coût | Recharge | Durée | Portée | Réactif |
|---|---|---|---|---|---|---|---|---|
| Réincarnation | Reincarnation | `20608`@30 | instantané | — | 60 min | — | soi | 1× Ankh (objet `17030`) |
| Loup fantôme | Ghost Wolf | `2645`@20 | 3 s | 100 | — | infini | soi | — |
| Rappel astral | Astral Recall | `556`@30 | 10 s | 150 | 15 min | — | soi | — |
| Expiation | Purge | `370`@12, `8012`@32 | instantané | 10 % base | — | — | 30 m | — |
| Guérison du poison | Cure Poison | `526`@16 | instantané | 9 % base | — | — | 30 m | — |
| Guérison des maladies | Cure Disease | `2870`@22 | instantané | 9 % base | — | — | 30 m | — |
| Respiration aquatique | Water Breathing | `131`@22 | instantané | 50 | — | 10 min | 30 m | 1× Shiny Fish Scales (objet `17057`) |
| Marche sur l’eau | Water Walking | `546`@28 | instantané | 95 | — | 10 min | 30 m | 1× Fish Oil (objet `17058`) |
| Double vue | Far Sight | `6196`@26 | 2 s | 80 | — | 1 min | illimitée | — |
| Esprit ancestral | Ancestral Spirit | `2008`@12, `20609`@24, `20610`@36, `20776`@48, `20777`@60 | 10 s | 90 % base | — | — | 30 m | — |
| Explosion de lave | Lava Burst | `408490`@30, `1238299`@40, `1238300`@50, `1326047`@60 | 2.5 s | 135 → 265 | 10 s | — | 30 m | — |
| Remous | Riptide | `408521`@40, `1239242`@50, `1239243`@60 | instantané | 245 → 385 | 6 s | 15 s | 40 m | — |
| Courroux naturel | Stormstrike | `17364`@40 | instantané | 8 % base | 8 s | 12 s | 5 m | — |
| Chaîne d'éclairs | Chain Lightning | `421`@32, `930`@40, `2860`@48, `10605`@56 | 2 s | 145 → 315 | 6 s | — | 30 m | — |
| Eclair | Lightning Bolt | `403`@1, `529`@8, `548`@14, `915`@20, `943`@26, `6041`@32, `10391`@38, `10392`@44, `15207`@50, `15208`@56 | 1.5 s | 15 → 220 | — | — | 30 m | — |
| Vague de soins | Healing Wave | `331`@1, `332`@6, `547`@12, `913`@18, `939`@24, `959`@32, `8005`@40, `10395`@48, `10396`@56, `25357`@60 | 1.5 s | 25 → 620 | — | — | 40 m | — |
| Vague de soins inférieurs | Lesser Healing Wave | `8004`@20, `8008`@28, `8010`@36, `10466`@44, `10467`@52, `10468`@60 | 1.5 s | 105 → 380 | — | — | 40 m | — |
| Salve de guérison | Chain Heal | `1064`@40, `10622`@46, `10623`@54 | 2.5 s | 260 → 405 | — | — | 40 m | — |

Réincarnation : sort passif `20608` (niveau 30), résurrection `21169` avec 20 % de vie et de mana, catégorie de recharge
`1161` de **3600 s** ; le talent Réincarnation améliorée (`16184`, 2 rangs) retire 10 min par rang.
Loup fantôme : `2645` « Only useable outdoors » ; le talent Loup fantôme amélioré (`16262`) le remplace par `1238640`,
utilisable en intérieur.

## 7. Objets

| Objet (frFR) | Nom anglais | Objet | Rôle | Pile | Unique | Prix d'achat |
|---|---|---|---|---|---|---|
| Totem de terre | Earth Totem | `5175` | catégorie de totem 2 (Terre) | 1 | oui | — |
| Totem de feu | Fire Totem | `5176` | catégorie de totem 4 (Feu) | 1 | oui | — |
| Totem d'eau | Water Totem | `5177` | catégorie de totem 5 (Eau) | 1 | oui | — |
| Totem d'air | Air Totem | `5178` | catégorie de totem 3 (Air) | 1 | oui | — |
| Ankh | Ankh | `17030` | réactif de Réincarnation | 5 | non | 20 pa |
| Ecailles de poisson brillantes | Shiny Fish Scales | `17057` | réactif de Respiration aquatique | 20 | non | 30 pc |
| Huile de poisson | Fish Oil | `17058` | réactif de Marche sur l'eau | 20 | non | 30 pc |

Aucun objet de la table `ItemSparse` ne porte la catégorie de totem `367` « Elemental Totem » (masque 15, les quatre
éléments) : dans ce build, seuls les quatre objets de quête ouvrent les totems.

## 8. Arbre de talents du chamane (Forever)

Les talents de Forever sont dans les tables `Trait*` (arbre `1082`, lié à la ligne de compétence 373) ; la table `Talent`
du build ne contient que l'ancien arbre vanilla. Points requis d'après `TraitCond.SpentAmountRequired`.

**Élémentaire** : Convection (`16039`, 5 rangs, 0 pts) ; Commotion (`16035`, 5 rangs, 0 pts) ; Dévastation élémentaire (`30160`, 3 rangs, 5 pts) ; Réverbération (`16040`, 5 rangs, 5 pts) ; Empressement élémentaire (`16578`, 3 rangs, 5 pts) ; Appel des flammes (`16038`, 3 rangs, 5 pts) ; Focalisation élémentaire (`16164`, 1 rang, 10 pts) ; Protection contre les éléments (`28996`, 3 rangs, 10 pts) ; Épreuve du feu (`16086`, 2 rangs, 15 pts) ; Oeil du cyclone (`29062`, 3 rangs, 15 pts) ; Lien terrestre (`1222988`, 1 rang, 15 pts) ; Allonge élémentaire (`28999`, 2 rangs, 20 pts) ; Explosion de lave (`408490`, 1 rang, 20 pts) ; Surcharge de foudre (`408438`, 3 rangs, 20 pts) ; Fureur élémentaire (`16089`, 5 rangs, 25 pts) ; Maîtrise élémentaire (`16166`, 1 rang, 30 pts).

**Amélioration** : Emprise de la terre (`16043`, 2 rangs, 0 pts) ; Frappe foudroyante (`16255`, 5 rangs, 0 pts) ; Connaissance ancestrale (`17485`, 5 rangs, 0 pts) ; Totems gardiens (`16258`, 2 rangs, 5 pts) ; Dextérité mentale (`415140`, 3 rangs, 5 pts) ; Loup fantôme amélioré (`16262`, 2 rangs, 5 pts) ; Bouclier de foudre amélioré (`16261`, 3 rangs, 5 pts) ; Armes élémentaires (`16266`, 3 rangs, 10 pts) ; Focalisation chamanique (`1223030`, 1 rang, 10 pts) ; Anticipation (`16254`, 3 rangs, 10 pts) ; Résistance (`16252`, 5 rangs, 15 pts) ; Rafale (`16256`, 5 rangs, 15 pts) ; Courroux naturel (`17364`, 1 rang, 15 pts) ; Armes spirituelles (`16268`, 1 rang, 20 pts) ; Rapidité mentale (`30812`, 2 rangs, 20 pts) ; Frappe-tempête amélioré (`1223031`, 2 rangs, 20 pts) ; Arme du Maelström (`408498`, 5 rangs, 25 pts) ; Rage long-voyante (`425336`, 1 rang, 30 pts).

**Restauration** : Vague de soins améliorée (`16182`, 5 rangs, 0 pts) ; Focalisation des flots (`16179`, 5 rangs, 0 pts) ; Pleine conscience (`1223033`, 3 rangs, 5 pts) ; Grâce naturelle (`29187`, 3 rangs, 5 pts) ; Focalisation totémique (`16173`, 5 rangs, 5 pts) ; Réincarnation améliorée (`16184`, 2 rangs, 5 pts) ; Guérison des anciens (`16176`, 3 rangs, 10 pts) ; Focalisation des soins (`16181`, 3 rangs, 10 pts) ; Bouclier d’eau (`408510`, 1 rang, 10 pts) ; Maîtrise des flots (`16194`, 5 rangs, 15 pts) ; Totems de restauration (`16187`, 5 rangs, 15 pts) ; Totem de Vague de mana (`16190`, 1 rang, 15 pts) ; Flots de soins (`29206`, 3 rangs, 20 pts) ; Rapidité de la nature (`16188`, 1 rang, 20 pts) ; Purification (`16178`, 5 rangs, 25 pts) ; Remous (`408521`, 1 rang, 30 pts).

50 talents. Pas de Maîtrise totémique dans cet arbre : le rayon des totems de buff vient des tables (30 m).

## 9. Quêtes des objets-totems (base du dépôt)

Source : `data/forever/quests.jsonl` (quêtes dont `requiredClasses` contient le chamane, masque 64). Camp d'après
`requiredRaces` : `8589934770` = Horde, `4294967373` = Alliance, `8589934592` = une race propre à Forever.

| Quête | Nom français (base) | Niveau requis | Horde | Alliance | Autre race |
|---|---|---|---|---|---|
| Call of Earth | L'appel de la terre | 3 | `1516`, `1517`, `1518`, `1519`, `1520`, `1521`, `92466`, `92467`, `92468` | `94373`, `94374`, `94375`, `96243` | — |
| Call of Fire | L'appel du feu | 10 | `1522`, `1523`, `1524`, `1525`, `1526`, `1527`, `2983`, `2984` | `94449`, `94465`, `94466`, `94467`, `94468` | `97243`, `97244`, `97245`, `97257` |
| Call of Water | L'appel de l'eau | 20 | `63`, `96`, `100`, `220`, `1103`, `1528`, `1529`, `1530`, `1534`, `1535`, `1536`, `2985`, `2986` | `94494`, `94495`, `94497`, `94499`, `94500`, `94501`, `94502`, `94503`, `94505` | — |
| Call of Air | L'appel de l'air | 30 | `1531`, `1532` | `94789` | — |

