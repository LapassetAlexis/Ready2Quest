# Ready2Quest : aide de classe « Chamane », état des lieux et plan

Document de recherche et de conception, écrit le 2026-11-30. Aucun code de l'addon n'a été écrit : il attend ta validation du plan, puis une maquette réelle pour chaque écran touché.

- Données du jeu : tables du client **1.60.1.70753** (wago.tools). Les tableaux complets, produits par script, sont dans [`DONNEES-CLIENT.md`](DONNEES-CLIENT.md).
- Règles de l'interface de programmation : code d'interface de Blizzard pour Forever, dépôt `Gethe/wow-ui-source`, branche `forever`, version **1.60.1.71139** (commit `d9c22e3`, 2026-11-25).
- Code de Ready2Quest lu dans ce worktree (version 2.1.0).

Ce qui est **vérifié** et ce qui ne l'est pas est dit à chaque fois. Rien de ce qui touche au comportement en combat n'a pu être essayé en jeu depuis ce poste : c'est l'objet de la sonde du lot 0.

---

## Décisions prises

| Date | Décision | D'où elle vient |
|---|---|---|
| 2026-11-30 | La barre de totems du jeu n'est pas un acquis : aucune n'est visible sur ton chamane (niveau 8 ou 9) | ton constat en jeu |
| 2026-11-30 | Pour poser les totems : une roue à la manière d'OPie, sur une touche tenue, totems groupés par élément | ta demande |
| 2026-11-30 | Disposition de la roue : **B, quartiers et favori** | ton choix après essai de la maquette |

Pistes fermées par ces décisions : ne rien faire pour la pose ; une macro `/castsequence` tenue par Ready2Quest ; une barre de totems à boutons ; une roue simple à parts égales (disposition A).

En attente : la validation de ce plan et l'ordre de livraison (question 1, section 6).

---

## 1. En bref

1. **La pièce principale est la roue des totems** (section 4 pour la spécification, lot R pour la réalisation). Une touche tenue, la roue s'ouvre sous le curseur ; geste court vers un élément, son totem favori part ; geste long, le totem visé ; au centre, rien. Faisable en combat d'après le code du client (un bouton sécurisé invisible, le choix de la part calculé en code sécurisé). La maquette de référence a été jouée. Reste à le prouver en jeu : c'est le but de la première bêta.
2. **Forever a déjà beaucoup changé le chamane.** Les totems de buff durent 5 minutes, leur recharge globale est de 1 s, les armes enchantées durent 60 minutes ; le jeu ajoute l'Appel des éléments, des ancêtres et des esprits (niveaux 20, 30 et 40), un Rappel totémique qui rend 25 % du mana, une Projection totémique et un cadre de suivi des totems sous le portrait.
3. **La barre de totems du jeu n'est pas un acquis.** Son code est dans le client et trois addons de Forever disent s'y greffer, mais il n'y en a pas sur ton chamane. Je l'avais donnée pour présente sur la seule lecture du code : c'était une déduction, pas un fait (section 2.2). La roue n'en dépend pas.
4. **Des addons existent déjà** : Kedge's Totem Ring fait une roue de totems pour Forever, OPie tourne sur Forever ; Forever Totems, Shaman Alert Forever, TotemWatch et TotemBars font barres et rappels. Notre roue n'a de sens que par ce qu'elle ajoute : elle se remplit seule, sait ce qui est posé et ce qui manque, et vit dans Ready2Quest (section 3).
5. **Autour de la roue**, ce que ni le jeu ni ces addons ne font :
   - dans le **check avant le départ** : les objets-totems selon le niveau (avec la quête à faire), l'arme enchantée, l'Ankh et la Réincarnation ;
   - dans le **module Combat** : l'icône « le horion tue », sur le modèle du Mot de l'ombre : Mort du prêtre ;
   - à la **mort** : « Réincarnation prête, relève-toi ici » avant le conseil course ou guérisseur ;
   - **en route** : rappels hors combat (arme qui s'éteint, Rappel totémique qui rendrait du mana, bouclier) et alerte « totem détruit ».
6. **La grande inconnue est le combat, pour tout ce qui lit.** Le client déclare secrètes en combat les informations des totems, des auras et des recharges. La roue, elle, ne lit rien : elle lance. Une sonde à lancer en jeu (lot 0) tranche pour le reste.
7. **Les données seront générées**, pas recopiées : 68 sorts de totem, 22 enchantements d'arme, 17 rangs de horion. Blizzard annonce des ajustements du chamane pour début 2027 (titre d'un article Icy Veins, texte non lu) : un générateur évite de tout refaire à la main.

Ordre proposé : 2.2.0 = la sonde et la roue ; 2.3.0 = le check, la mort et le horion ; 2.4.0 = les rappels en route et les totems en combat. C'est la question 1.

---

## 2. État des lieux

### 2.1 Le chamane de Forever d'après les tables du client

Détail, identifiants et rangs : [`DONNEES-CLIENT.md`](DONNEES-CLIENT.md). L'essentiel pour le plan :

| Sujet | Fait vérifié dans les tables | Différence avec vanilla |
|---|---|---|
| Totems | 21 totems, 68 sorts. Emplacements du client : Feu 1, Terre 2, Eau 3, Air 4. Un totem par élément. | Totem Nova de feu et Totem de Tranquillité de l'air retirés |
| Durée | Totems de buff : 5 min. Incendiaire 30 à 55 s, Magma 20 s, Griffes de pierre 15 s, Lien terrestre et Glèbe 45 s, Vague de mana 13 s | 2 min avant |
| Recharge globale | 1 s pour tous les sorts de totem (`SpellCooldowns.StartRecoveryTime`) | 1,5 s avant |
| Rayon | Auras de groupe : rayon 30 m (`SpellRadius`), pour Peau de pierre, Force de la Terre, résistances, Fontaine de mana, Furie-des-vents… Pas de talent Maîtrise totémique dans l'arbre de Forever | 20 m, 30 avec le talent |
| Objets-totems | Chaque sort de totem exige l'objet de son élément (`SpellTotems.RequiredTotemCategoryID`) : Totem de terre `5175`, de feu `5176`, d'eau `5177`, d'air `5178`. Uniques, liés, non vendus. Aucun objet « tous éléments » dans ce build | inchangé |
| Barre de totems | Appel des éléments `66842` (niveau 20), Appel des ancêtres `66843` (30), Appel des esprits `66844` (40) : 3 s d'incantation, posent jusqu'à 4 totems choisis dans la barre | ajout |
| Rappel totémique | `36936`, niveau 20, instantané : détruit les totems et rend 25 % du mana de chacun | ajout |
| Projection totémique | `437009`, niveau 22, recharge 1 min, 25 % du mana de base : déplace les totems à 30 m | ajout |
| Nova de feu | Sort `408341` à `408345` (niveaux 12 à 52) : dégâts autour du totem de feu actif, recharge 10 s | remplace le totem |
| Armes enchantées | Croque-roc (niveau 1), Langue de feu (10), Arme de givre (20), Furie-des-vents (30). 22 enchantements, tous de 3600 s | 5 min avant |
| Boucliers | Bouclier de foudre `324`… (niveau 8, 7 rangs) : 3 charges, 10 min. Bouclier d'eau `408510` : talent de Restauration (10 points). Pas de Bouclier de terre | Bouclier d'eau ajouté |
| Réincarnation | Passif `20608`, niveau 30, 1 Ankh (`17030`, pile de 5, 20 pa), recharge de **60 min** (catégorie `1161`). Talent Réincarnation améliorée : 10 min de moins par rang (2 rangs). Retour à 20 % de vie et de mana | inchangé |
| Loup fantôme | `2645`, niveau 20, 3 s d'incantation, +40 % de vitesse, extérieur seulement. Le talent Loup fantôme amélioré le rend utilisable en intérieur (sort de remplacement `1238640`) | l'intérieur est nouveau |
| Horions | Terre `8042`… (niveau 4), Flammes `8050`… (10), Givre `8056`… (20). Instantanés, 20 m, recharge commune de 6 s. Le Horion de terre interrompt (2 s) | inchangé |
| Sorts ajoutés par talents | Explosion de lave (20 points en Élémentaire, rangs appris aux niveaux 30 à 60), Remous (30 points en Restauration), Courroux naturel (15 points en Amélioration), Rage long-voyante (30 points), Arme du Maelström, Surcharge de foudre | ajouts |

**Existe-t-il pour le chamane l'équivalent du Mot de l'ombre : Mort du prêtre ?** Non, pas au sens d'un sort qui punit s'il ne tue pas. Les sorts neufs (Explosion de lave, Remous, Nova de feu, Rappel et Projection totémiques, Appels) n'ont pas de contrecoup. L'idée qui se transpose est l'autre moitié : savoir quand un sort **instantané** achève la cible. Pour le chamane, c'est le horion (section 3, fonction C3).

**Trois pièges relevés dans les données**, utiles à quiconque reprendra ce travail :
- le build contient encore les sorts de runes de Season of Discovery (Bouclier de terre, Totem leurre, Fouet de lave…) : `SkillLineAbility.AcquireMethod` = 3 veut dire « jamais appris » ; ils sont écartés ;
- la table `Talent` du build ne contient que l'ancien arbre vanilla : les vrais talents de Forever sont dans les tables `Trait*` (arbre `1082`) ;
- la description du Totem de Peau de pierre cite deux effets (30 m et 20 m) : le rayon exact en jeu reste à mesurer, sans conséquence pour le plan (aucune fonction ne calcule de distance au totem).

### 2.2 Ce que le jeu affiche déjà

Lu dans le code d'interface de Forever, où le type de jeu s'appelle `camelot`, dans la famille `mainline`. Attention à la portée de cette lecture : le code dit qu'un élément est chargé, pas qu'il s'affiche. Le client décide de l'afficher avec des fonctions dont la règle ne se lit pas d'ici. Seul ce que tu vois en jeu fait foi, et tu as déjà corrigé un point (la barre de totems).

| Élément natif | Fichier | Ce qu'il fait |
|---|---|---|
| Cadre des totems | `Blizzard_UnitFrame/Mainline/TotemFrame.lua` | dans le code : sous le portrait, une icône et un minuteur par totem actif, clic droit pour le détruire. Annoncé par Blizzard (« Totems now have a tracking UI showing which totems are active and their remaining duration »). Lu, pas vu en jeu d'ici : à confirmer en posant un totem |
| Barre de totems | `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua` (chargée pour `camelot`), `Camelot/MultiCastActionBarOverrides.lua` | dans le code : un bouton par élément avec menu des totems connus, le bouton d'Appel (3 jeux), le bouton de Rappel. **Pas visible sur ton chamane** (ton constat du 2026-11-30) : voir l'encadré ci-dessous |
| Arme enchantée | `Blizzard_BuffFrame/BuffFrame.lua` (`UpdateTemporaryEnchantmentBuffs`) | l'enchantement d'arme et son temps restant parmi les buffs |
| Réincarnation | `Blizzard_StaticPopup_Game/GameDialogDefs.lua` (`C_DeathInfo.GetSelfResurrectOptions`) | le bouton de la fenêtre de mort |

Ce que le jeu ne fait pas : prévenir. Aucun de ces éléments ne dit « ton arme n'est plus enchantée », « ton totem vient d'être détruit », « il te manque le totem de feu », « tu peux te relever ».

**La barre de totems : ce qui est établi, ce qui ne l'est pas** (corrigé le 2026-11-30 après ton retour)

- *Établi par le code du client.* Le cadre `MultiCastActionBarFrame` est chargé pour Forever. Il est déclaré caché (`hidden="true"` dans `MultiCastActionBarFrame.xml`) et ne se montre que si au moins un emplacement est actif : `self:SetShown((self.isInEditMode or self.numActiveSlots > 0) and self.inMainActionBarState)`. Un emplacement est actif quand `GetTotemInfo(slot) and GetMultiCastTotemSpells(slot)` répondent ; ces deux fonctions sont dans le client, leur règle ne se lit pas d'ici. Le mode Édition a une case « Barre de totems » (`HUD_EDIT_MODE_TOTEM_ACTION_BAR_LABEL`, branchée pour Forever dans `Blizzard_EditMode/Camelot/EditModeManagerOverrides.lua`). Le fichier des raccourcis de Forever (`Bindings_Camelot.xml`) n'a pas de section pour cette barre, alors que les libellés existent (« Fonctions de la barre de totems du chaman »).
- *Dit par des tiers.* Trois fiches d'addons pour Forever en parlent comme d'un élément du jeu : « the game's own totem bar, so Call of the Elements places exactly the totems you configured » (Forever Totems, « built and tested on the Forever beta »), « your native Totem Bar » (Alchemy ShamanTotemTimers), « sets up the game's totem bar for you » (TotemWatch). Le moteur de combat importé dans Ready2Quest traite ses boutons (`Combat/Modules/SpellDamageInfo/Core.lua:1187`). Aucune de ces sources ne dit à quel niveau elle apparaît.
- *Constaté par toi en jeu.* Aucune barre de totems sur ton chamane.
- *Inconnu.* Ce qui rend un emplacement actif : avoir l'objet-totem et un totem de l'élément, ou connaître l'Appel des éléments (niveau 20), ou autre chose. Pour Wrath, warcraft.wiki.gg (page « Totem Bar », lue par résumé) décrit une barre présente avant le sort d'ensemble ; rien ne dit que Forever fait pareil.
- *Pour trancher en jeu*, trois gestes :
  1. Échap, « Mode Édition » : y a-t-il une case « Barre de totems » ? La cocher montre où la barre se placerait.
  2. `/dump MultiCastActionBarFrame and MultiCastActionBarFrame.numActiveSlots`
  3. `/dump GetTotemInfo(2)` puis `/dump GetMultiCastTotemSpells(2)` (2 = Terre).
  La sonde du lot 0 les fera d'elle-même.

### 2.3 Ce qu'un addon peut lire

Source : les fichiers `Blizzard_APIDocumentationGenerated/*.lua` de la branche `forever`. Le client annote chaque fonction : sans annotation « Secret », la valeur est lisible ; avec, elle devient opaque quand la restriction joue.

| Donnée | Fonction ou événement | Ce que dit le client | Conséquence |
|---|---|---|---|
| Totem actif, nom, début, durée, icône, sort | `GetTotemInfo(slot)` (7 retours), `GetTotemTimeLeft(slot)` | `SecretWhenTotemSlotSecret` : secret « when combat, encounter, challenge mode, or PvP match addon restrictions are in effect », sauf sort de totem marqué jamais secret | lisible hors combat ; en combat, à sonder totem par totem |
| Durée d'un totem, sous forme d'objet | `GetTotemDuration(slot)` → objet durée | pas d'annotation secrète sur la fonction ; l'objet se donne à une barre (`StatusBar:SetTimerDuration`), à un texte lié (`DurationTextBinding`) ou à une courbe (`EvaluateRemainingDuration`) | un minuteur peut s'afficher en combat sans qu'on lise la valeur |
| Un totem est posé ou disparaît | événement `PLAYER_TOTEM_UPDATE(totemSlot)` | aucune annotation secrète | on sait qu'un emplacement a changé, pas pourquoi |
| Le chamane lance un sort | `UNIT_SPELLCAST_SUCCEEDED(unit, castGUID, spellID)` | secret seulement si l'unité n'est ni le joueur ni son familier | on sait quel totem ou quel horion le joueur vient de lancer (déjà utilisé par `CombatDeath.lua`) |
| Savoir d'avance si c'est secret | `C_Secrets.ShouldTotemSlotBeSecret(slot)`, `ShouldTotemSpellBeSecret(spellID)`, `ShouldSpellAuraBeSecret`, `ShouldSpellCooldownBeSecret`, `ShouldUnitPowerBeSecret`, `HasSecretRestrictions()` ; `C_RestrictedActions.IsAddOnRestrictionActive(type)` | fonctions de consultation, sans secret | la sonde du lot 0 les interroge |
| Arme enchantée | `C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)` → `enchantID`, `remainingTimeMs`, `chargesRemaining` ; `C_Item.GetWeaponEnchantInfo(slot)` → liste avec `enchantType`, `timeLeft`, `enchantIconID` | aucune annotation secrète. `GetWeaponEnchantInfo()` n'est plus qu'une fonction de compatibilité (`Blizzard_Deprecated/Shared/Deprecated_12_1_0.lua`) | lisible, à confirmer en combat |
| Auras du joueur (bouclier, aura d'un totem) | `C_UnitAuras.GetPlayerAuraBySpellID` | `SecretWhenUnitAuraRestricted` et `RequiresNonSecretAura` : rien en combat sauf sort marqué jamais secret | bouclier et « suis-je à portée du totem » : hors combat seulement |
| Recharge d'un sort | `C_Spell.GetSpellCooldown` | `startTime` et `duration` secrets en combat ; **`isActive`, `isEnabled`, `isOnGCD` marqués `NeverSecret`** | « le horion est-il en recharge ? » se lit par `isActive` ; un compte à rebours maison au lancer reste en secours, comme pour le prêtre |
| Portée d'un sort | `C_Spell.IsSpellInRange` | aucune annotation secrète | lisible (déjà utilisé par le module Portée) |
| Coût d'un sort | `C_Spell.GetSpellPowerCost` | aucune annotation secrète | le mana que rendrait le Rappel totémique se calcule |
| Mana du joueur | `UnitPower`, `UnitPowerMax` | `SecretWhenUnitPowerRestricted` : secret pour les types de ressource non marqués jamais secrets | à sonder ; aucune fonction du plan n'en dépend |
| Vie de la cible | `UnitHealth` | secrète (fait déjà établi par le module Combat) | comparaison par barre de statut invisible, comme `CombatDeath.lua` |
| Incantation de la cible | `UnitCastingInfo`, `UNIT_SPELLCAST_START` | secrets pour toute unité autre que le joueur et son familier | une aide à l'interruption ne saura pas quel sort est lancé |
| Objets en sac | `C_Item.GetItemCount` | lisible (déjà utilisé par le check) | Ankh, objets-totems |
| Résurrection sur soi | `C_DeathInfo.GetSelfResurrectOptions()` | utilisée par la fenêtre de mort du jeu | « Réincarnation prête » se lit sans calcul de recharge |
| Position du joueur | `C_Map.GetPlayerMapPosition` | aucune annotation secrète dans la doc ; la fiche de l'addon TotemWatch affirme que la position est cachée en combat | à sonder ; utile seulement hors combat dans le plan |

**Actions protégées.** `DestroyTotem` ne peut être appelée que par du code sécurisé (warcraft.wiki.gg). Un addon ne pose pas un totem et ne relance pas un sort : il peut seulement créer, hors combat, un bouton sécurisé que le joueur clique. Forever Totems le fait (clic gauche pour lancer, clic droit pour détruire), donc c'est possible sur Forever ; les réglages d'un tel bouton ne changent pas en combat.

**Non vérifié, à sonder en jeu** : ce que renvoie `GetTotemInfo` en combat pour chaque totem ; si un Appel des éléments déclenche un `UNIT_SPELLCAST_SUCCEEDED` par totem posé ; si l'arme enchantée reste lisible en combat ; si la recharge de la Réincarnation (`20608`) se lit ; si la barre de totems garde des rangs périmés après une visite chez le maître.

### 2.4 Les besoins réels d'un chamane en quête et en donjon

Sources : guides Classic et pages d'addons, relevés par recherche déléguée le 2026-11-30. Plusieurs guides étaient illisibles (Wowhead et Icy Veins en 403) : cette partie est moins solide que les deux précédentes, et aucun retour de joueur n'a pu être lu.

- **Les objets-totems viennent de quêtes de classe** aux niveaux 4, 10, 20 et 30 ; sans l'objet, les totems de l'élément ne se lancent pas. « Your earth and fire totems are absolutely essential » (Warcraft Tavern). Sur Forever, le chamane nain de l'Alliance a ses propres quêtes (guide Warcraft Tavern dédié). La base du dépôt les connaît toutes (`data/forever/quests.jsonl`, voir l'annexe, section 9).
- **L'arme enchantée** : Croque-roc jusqu'au niveau 30, Furie-des-vents ensuite ; les armes lentes restent en Croque-roc (Warcraft Tavern). Avec 60 minutes de durée, on l'oublie plus facilement qu'avec 5.
- **Le Bouclier de foudre** : 3 charges, 10 min. Warcraft Tavern déconseille de le relancer à chaque chute pendant le leveling (mana, règle des 5 secondes). Un rappel insistant serait donc un mauvais conseil en solo.
- **Les totems en solo** : Lien terrestre est « the most important totem for leveling » ; les totems d'eau et d'air sont souvent laissés de côté, l'Incendiaire ne sert qu'au combat sur place (noobtoboss). Le coût en mana de tout reposer est le frein principal, d'où l'intérêt du Rappel totémique de Forever.
- **Les totems en donjon** : Séisme, Purification du poison et des maladies se posent juste avant l'effet à contrer (Icy Veins) ; la Glèbe n'absorbe qu'un sort. Aucune source lue ne donne la correspondance donjon par donjon.
- **La Réincarnation** : niveau 30, un Ankh ; les sources donnent 30 min de recharge, les tables de Forever disent 60 (les tables font foi).
- **Le Loup fantôme** : le guide conseille la monture au-delà de 14 à 20 s de trajet ; avant le niveau 40, c'est le seul moyen d'aller plus vite.

### 2.5 Les addons qui existent déjà

Chiffres relevés sur CurseForge le 2026-11-30 par recherche déléguée. CurseForge refuse la lecture automatique depuis ce poste : je n'ai pas pu les relire moi-même. La fiche de Forever Totems a été lue deux fois, par deux recherches indépendantes qui concordent.

| Addon | Pour Forever ? | Ce qu'il fait | Limite qu'il annonce |
|---|---|---|---|
| Forever Totems (environ 4 000 téléchargements, v1.0.6 du 27/11/2026) | oui | barre à une case par élément, jeux de 4 totems, alertes d'expiration, de destruction et de sortie de portée, suivi de l'arme, minuteur de frappe | « Forever hides some data from addons » : données des totems cachées en combat ; il mémorise la durée et tient sa propre horloge ; pas d'alerte de Purge |
| Shaman Alert Forever (environ 3 000, v1.17.8 du 24/11/2026) | oui | rappels de bouclier, de totems et d'arme, minuteur de Vague de mana | « Shield missing and expiration detection is unavailable during combat in Forever » |
| TotemWatch (356, v1.4.0 du 11/11/2026) | oui | barre cliquable, modèles pour l'Appel des éléments, boutons d'urgence, conseils par boss, vérification avant le pull | contrôle de portée et totems des autres chamanes : hors combat seulement |
| TotemBars | oui | barres de minuteur natives du jeu | les barres ne se retrient pas tant que les valeurs sont cachées |
| WinduTotemMacro | oui | macro `/castsequence` générée | « Will not be modified in combat » |
| TotemTimers Classic (près de 4 millions de téléchargements) | pas de version Forever confirmée | minuteurs, Ankh, bouclier, arme, jeux de totems, macro | — |
| Kedge's Totem Ring (v2.9.0 du 22/11/2026) | oui | roue de totems sur une touche : « Hold the key and a ring opens at your cursor », un quart par élément, relâcher au centre annule | réglages par personnage ; fiche lue par recherche déléguée seulement |
| OPie (v8.10.5 du 30/11/2026) | oui (version de jeu 1.60.1 listée, problèmes connus marqués [Forever]) | anneaux d'actions généralistes : touche tenue, on relâche sur une part ; anneaux imbriqués ; au curseur ou au centre | pas d'anneau de totems fourni ; l'auteur conseille 8 parts au plus ; droits réservés, pas d'interface pour un autre addon |

Ce que j'en retiens :
- la barre cliquable, les jeux de totems et les minuteurs sont couverts par Forever Totems et TotemWatch, et par le jeu quand sa propre barre apparaît (condition inconnue, section 2.2) ;
- tous butent sur les mêmes murs en combat : auras et totems cachés. Ce n'est pas un manque de leur part, c'est le client ;
- **personne ne fait** la préparation (objets-totems et quêtes, Ankh dans un check noté), le conseil à la mort, ni la lecture « ce sort achève la cible ». C'est le terrain de Ready2Quest.

### 2.6 Ce que Ready2Quest fait déjà pour un chamane

| Déjà là | Où | Remarque |
|---|---|---|
| Ankh dans le check, dès le niveau 30 | `Checks.lua:299` (`ns.CLASS_REAGENTS.SHAMAN`) | ne regarde pas si la Réincarnation est apprise ni sa recharge |
| Bouclier de foudre ou d'eau parmi les buffs suivis | `Buffs.lua:104` (groupe exclusif `shaman-shield`), appris en observant les auras de 2 min et plus | fonctionne tel quel ; les auras de totem, sans durée, ne sont pas apprises (pas de faux manque) |
| Marche sur l'eau et Respiration aquatique reconnues comme buffs de situation | `Buffs.lua:166` | jamais réclamées en solo (test `buffs.lua:161`) |
| Portée : Éclair et Horion de terre | `Combat/Modules/Range/Range.lua:55` | coche et croix sur la barre de nom |
| DoT mortels, prédiction des sorts, chiffres des barres | moteur de combat importé | connaît Courroux naturel et Rage long-voyante (`CastPrediction/Auras.lua:121`) et la barre de totems (`SpellDamageInfo/Core.lua:1187`) |
| Rangs périmés dans les barres, nouveaux sorts non placés, Tout apprendre | `SpellRanks.lua`, `TrainAll.lua` | la barre de totems n'est pas vérifiée (à sonder) |
| Conseil à la mort (course ou guérisseur) | `Death.lua` | ne connaît pas la Réincarnation |

Les trous : objets-totems, arme enchantée, Réincarnation à la mort, tout ce qui se passe en route et en combat avec les totems, et l'icône du sort qui tue.

---

## 3. Fonctions candidates

Utilité : pour un chamane qui monte de 1 à 60 en quête et en donjon. Effort : petit (un fichier, quelques dizaines de lignes), moyen (un fichier neuf avec ses tests), gros (données à constituer ou nouvel écran complexe). Risque : ce qui peut mal tourner en jeu.

### Retenues

| # | Fonction | Utilité | Effort | Risque | Faisable ? |
|---|---|---|---|---|---|
| R | **Roue des totems** (ta demande) : une touche tenue ouvre une roue de tes totems groupés par élément, on relâche sur celui qu'on veut. Spécification en section 4, réalisation au lot R | forte : une seule touche pour tous les totems, à tout niveau | moyen à gros : bouton et code sécurisés, dessin de la roue, réglage du contenu, capture de touche | moyen : ne se prouve qu'en jeu ; doublon de Kedge's Totem Ring | oui d'après le code du client ; contenu figé pendant le combat |
| C1 | **Objets-totems dans le check** : au niveau 4, 10, 20, 30, si l'objet de l'élément n'est pas dans les sacs, le check le dit et nomme la quête (« Totem de feu manquant : quête L'appel du feu, niveau 10 ») ; s'il est à la banque, il le dit aussi | forte du niveau 4 au niveau 30, puis filet de sécurité | petit | faible | oui : `GetItemCount`, hors combat |
| C2 | **Arme enchantée dans le check** : « Arme Croque-roc manquante » ou « encore 4 min », main gauche comprise | forte | petit | faible | oui : `C_PaperDollInfo.GetTemporaryEnchantmentInfo`, enchantements reconnus par identifiant |
| C3 | **« Le horion tue »** : l'icône du horion s'allume sur la barre de nom de la cible quand le horion le plus fort, au plus bas de sa fourchette, l'achève. Même endroit et même mécanique que le Mot de l'ombre : Mort | forte : achever un fuyard avant qu'il ramène du monde, ne pas lancer 2,5 s d'Éclair sur une cible presque morte | moyen | moyen : justesse des dégâts (talents ignorés, donc en retard plutôt qu'en avance), créatures insensibles à la Nature | oui : vie secrète comparée par barre invisible, recharge par `isActive` et par compte au lancer |
| C4 | **Réincarnation à la mort** : « Réincarnation prête : relève-toi ici (20 % de vie et de mana) », ou « encore 12 min », ou « pas d'Ankh », au-dessus du conseil course ou guérisseur | moyenne : évite de libérer son esprit par réflexe | petit | faible | oui : `C_DeathInfo.GetSelfResurrectOptions`, on est hors combat une fois mort |
| C5 | **Ankh affiné** : réclamé seulement si la Réincarnation est apprise ; le détail du check donne la recharge (« Réincarnation dans 37 min ») | faible à moyenne | petit | faible, lecture de la recharge du passif à sonder | oui |
| C6 | **Rappels en route, hors combat** : une petite rangée d'icônes quand l'arme n'est plus enchantée ou va s'éteindre, quand le bouclier est tombé | forte pour l'arme, à doser pour le Bouclier de foudre (section 2.4) | moyen : nouvel élément à l'écran, maquette obligatoire | moyen : agacement si mal dosé | oui hors combat ; en combat, non pour le bouclier |
| C7 | **Rappel totémique conseillé** : après un combat, si des totems restent debout et que tu t'éloignes, l'icône du Rappel avec le mana qu'il rendrait (« +76 mana ») | moyenne : mana gagné à chaque combat, et un Totem incendiaire laissé derrière peut attirer un groupe | petit une fois C6 en place | moyen : détection de l'éloignement à sonder | oui hors combat : totems, auras et coûts lisibles |
| C8 | **Alerte « totem détruit »** : un son et une ligne quand un totem disparaît en combat avant sa fin (tué), ou expire en plein combat | moyenne en solo, forte en donjon (Séisme, Glèbe, Griffes de pierre) | moyen | moyen à fort : en combat, le client cache l'état des totems ; il faut tenir un registre à partir des lancers | probable : `PLAYER_TOTEM_UPDATE` et `UNIT_SPELLCAST_SUCCEEDED` sont lisibles ; dépend de la sonde |

### Possibles plus tard

| # | Fonction | Utilité | Effort | Risque | Verdict |
|---|---|---|---|---|---|
| C9 | **Loup fantôme** : une icône discrète après quelques secondes de course à pied, dehors, hors combat, du niveau 20 au niveau 40 | faible à moyenne | petit | agacement | en option dans C6, coupée par défaut |
| C10 | **Interruption prête** : signaler que la cible incante et que le horion est prêt et à portée | moyenne | moyen | fort : l'incantation de la cible est secrète, on ne saura ni quel sort ni s'il s'interrompt | à sonder, pas dans les deux premières versions |
| C11 | **Totems conseillés dans la fiche de donjon** (peur → Séisme, poison → Purification…) | moyenne | gros : la base n'a aucune donnée de danger par donjon (`DungeonData.lua`), il faut la constituer et la sourcer | fort : un mauvais conseil vaut moins que pas de conseil | sujet à part : « dangers du donjon » servirait à toutes les classes |
| C12 | **Rangs périmés dans la barre de totems** | faible à moyenne | moyen | à sonder : la barre se met peut-être à jour seule | après la sonde |

### La roue : ce qui existe déjà, et ce que Ready2Quest y ajoute

- **OPie tourne sur Forever** : CurseForge liste la version de jeu 1.60.1, et la page des problèmes connus de l'auteur a des entrées marquées [Forever]. On peut y fabriquer soi-même un anneau de totems. Licence « All Rights Reserved », pas d'interface publique trouvée pour lui fournir un anneau depuis un autre addon : Ready2Quest ne peut pas s'appuyer dessus, il lui faut sa propre roue.
- **Kedge's Totem Ring** (CurseForge, pour Forever, v2.9.0 du 22/11/2026) est déjà une roue de totems : « A radial totem menu for shamans, on a single key », « Hold the key and a ring opens at your cursor ». D'après sa fiche (lue par recherche déléguée, pas par moi) : un quart par élément, utilisable en combat. C'est une vraie alternative : si la nôtre ne te paraît pas valoir le travail, elle est là.
- **Ce que la roue de Ready2Quest ajoute** : elle se remplit seule avec tes totems (rang le plus haut, nouveaux totems à mesure que tu les apprends) ; le geste court vers le favori ; elle montre ce qui est déjà posé et ce qui manque (objet-totem absent, avec la quête) ; elle parle français, anglais et espagnol ; elle partage ses données avec le check et les rappels.
- Je l'avais d'abord écartée avec « tout ce qui lance un sort ». À tort : une roue n'est pas une barre. Rien de permanent à l'écran, pas de menus à ouvrir en combat, un seul bouton sécurisé.

### Écartées

| Idée | Pourquoi non |
|---|---|
| Minuteurs de totems | le cadre natif les affiche déjà sous le portrait (à confirmer en jeu, comme la barre) |
| « Hors de portée de tes totems » en combat | l'aura du totem sur le joueur est secrète en combat ; aucune fonction ne donne la distance à un totem. Version hors combat reprise dans C7 |
| Alerte de Purge (buff magique sur la cible) | les auras ennemies sont secrètes en combat. Forever Totems y a renoncé pour la même raison |
| Bouclier tombé, en combat | aura du joueur secrète en combat. Shaman Alert Forever y a renoncé. Si la sonde montre que le Bouclier de foudre est marqué jamais secret, C6 s'étendra au combat sans autre travail |
| Poser ou relancer à la place du joueur | interdit par le client |
| Suivre le mana en combat, conseiller de boire | ressource probablement secrète en combat ; le check et le camp couvrent déjà le hors combat |
| Qui, dans le groupe, n'a pas mon totem | auras des autres secrètes en combat ; TotemWatch le fait hors combat |
| Réactifs de Marche sur l'eau et de Respiration aquatique dans le check | sorts de situation : les réclamer à chaque départ serait du bruit |

---

## 4. La roue des totems : spécification (disposition B)

Référence : la maquette jouée dans le fil de discussion le 2026-11-30 (fichier `~/Projects/ReadyToQuest-archive/design-docs/r2q-chamane/roue-totems-b-reference.html`, hors dépôt parce qu'il affiche des icônes du jeu ; il se reconstruit avec `docs/r2q-chamane/outils/`). Cette section la décrit en mots et en chiffres pour que le code et les tests aient une référence écrite. Les longueurs sont en points d'interface, à l'échelle 100 % de la roue.

### 4.1 Le geste

1. **Appui** sur la touche choisie : la roue s'ouvre, centrée sous le curseur (ou au centre de l'écran, au réglage). Trop près d'un bord, son centre est ramené vers l'intérieur pour qu'elle tienne à l'écran.
2. **Touche tenue** : la part sous le curseur s'éclaire ; le nom du totem et son effet s'affichent sur une plaque sous la roue (au-dessus si la roue est en bas de l'écran).
3. **Relâchement** : le totem de la part visée est lancé. Au centre : rien.
4. Un totem par geste. Entre deux gestes, la recharge globale des totems (1 s) s'applique : le jeu refuse un lancer trop tôt, la roue ne met rien en file d'attente.

### 4.2 La forme

**Les secteurs.** Seuls les éléments qui ont au moins un totem dans la roue ont un secteur ; ils se partagent le cercle à parts égales, dans l'ordre du jeu (Terre, Feu, Eau, Air), dans le sens des aiguilles d'une montre à partir du haut.

| Éléments dans la roue | Secteurs | Centres des secteurs |
|---|---|---|
| 1 (ton chamane aujourd'hui : Terre) | tout le tour | — |
| 2 (niveau 10 : Terre, Feu) | deux moitiés | haut, bas |
| 3 (niveau 20 : + Eau) | trois tiers | haut, bas à droite, bas à gauche |
| 4 (niveau 30 : + Air) | quatre quarts | haut, droite, bas, gauche |

Les directions bougent donc trois fois pendant la montée en niveau (aux niveaux 10, 20 et 30), puis plus jamais.

**Les zones**, par distance au centre :

| Zone | Distance | Ce qui part au relâchement |
|---|---|---|
| Centre | moins de 30 | rien (ou le Rappel totémique, si l'option est cochée, à partir du niveau 20) |
| Couronne intérieure, **geste court** | de 30 à 86 | le totem **favori** de l'élément visé |
| Couronne extérieure, **geste long** | 86 et au-delà (dessinée jusqu'à 152, tout ce qui est plus loin compte aussi) | le totem **visé** parmi ceux de l'élément |

Dans la couronne extérieure, le secteur est partagé à parts égales entre les totems de l'élément, dans l'ordre où le chamane les apprend : une place ne bouge que si l'on ajoute ou retire un totem de cet élément. Avec un seul élément, la première part est centrée en haut.

**La taille des cibles**, avec quatre éléments (le cas le plus serré) :

| Totems d'un élément | Angle d'une part | Largeur à 86 | Largeur à 119 (milieu de la couronne) | Largeur à 152 |
|---|---|---|---|---|
| 1 | 90° | 135 | 187 | 239 |
| 2 | 45° | 68 | 93 | 119 |
| 3 | 30° | 45 | 62 | 80 |
| 4 | 22,5° | 34 | 47 | 60 |
| 5 | 18° | 27 | 37 | 48 |
| 6 | 15° | 23 | 31 | 40 |

Le favori, lui, a tout le secteur : 91 de large au milieu de la couronne intérieure avec quatre éléments, davantage avant le niveau 30. Conseil affiché dans le réglage : quatre totems au plus par élément ; au-delà, la page prévient que les cibles deviennent étroites, sans l'interdire.

### 4.3 Le contenu

- **Par personnage.** Pour chaque élément : les totems cochés, et un favori parmi eux.
- **Par défaut** : jusqu'à trois totems par élément, pris dans un ordre d'utilité en quête et en donjon, et le premier de cet ordre comme favori.
  - Terre : Force de la Terre, Peau de pierre, Lien terrestre, Séisme, Griffes de pierre.
  - Feu : Incendiaire, Magma, Langue de feu, Résistance au Givre.
  - Eau : Fontaine de mana, Guérisseur, Purification du poison, Vague de mana, Purification des maladies, Résistance au Feu.
  - Air : Furie-des-vents, Grâce aérienne, Glèbe, Résistance à la Nature, Mur des vents, Sentinelle.
- **Nouveau totem appris** : si son élément a moins de trois totems dans la roue, il y entre seul (et devient le favori s'il est le premier de son élément) ; sinon une ligne de chat cliquable le propose. Un réglage coupe l'ajout automatique.
- **Toujours le rang le plus haut appris.** Le sort de chaque part est mis à jour hors combat.
- **Objet-totem absent** (pas encore la quête, ou resté à la banque) : le secteur garde sa place, grisé ; la plaque dit pourquoi (« Totem de feu manquant : quête L'appel du feu ») ; rien ne part.
- **Aucun totem connu** (avant le niveau 4) : la touche ne fait rien et le dit une fois par session.

### 4.4 Ce qui s'affiche

- Les icônes des totems, celles du client, par identifiant.
- Un cercle clair autour du totem **déjà posé** de chaque élément : lu directement hors combat ; en combat, déduit des lancers du joueur (le client cache l'état des totems). La sonde dira si mieux est possible.
- La plaque du nom, sombre, pour que le texte reste lisible quel que soit le décor : nom du totem (donné par le jeu), effet en quelques mots (texte de Ready2Quest : 21 lignes, en français, anglais et espagnol), l'élément, et les mentions « favori » ou « déjà posé ».
- Contrastes mesurés sur les couleurs de la maquette, à reprendre en jetons `Theme` : sur la plaque `#0f1217`, titre 15,4, texte 12,7, or 8,9 ; couleurs d'élément Terre 9,2, Feu 7,2, Eau 7,9, Air 13,1. Sur une part éclairée `#2b3038`, la plus basse est Feu à 5,1. Tout est au-dessus de 4,5. Un test le garde.
- Pas de minuteur, pas de mana, pas de recharge sur la roue dans la première version.
- Écart assumé avec la maquette : les noms d'élément écrits autour de la roue passent sur la plaque, parce qu'en jeu le fond derrière la roue est le décor et ne garantit aucun contraste.

### 4.5 En combat : ce que fait le code sécurisé

Un addon ne lance pas un sort ; un bouton sécurisé, pressé par le joueur, le peut. Toute la décision se prend donc dans du code sécurisé, à partir d'attributs posés hors combat.

- **Deux cadres sécurisés, créés au chargement** : le bouton `Ready2QuestTotemWheel` (modèle `SecureActionButtonTemplate`, invisible, qui reçoit la touche à l'appui et au relâchement) et un cadre de la taille de l'écran (modèle `SecureHandlerBaseTemplate`, qui ne capte pas la souris) pour lire la position du curseur.
- **L'action part au relâchement** : attribut `useOnKeyDown = false` sur le bouton (`SecureActionButton_OnClick`, `Blizzard_FrameXML/SecureTemplates.lua:802`).
- **Un extrait sécurisé enveloppe le clic** (`SecureHandlerWrapScript`, `Wrapped_Click` dans `SecureHandlers.lua:272`). Il rend le nom de la part visée, et le bouton exécute les attributs de cette part (`type-<part>`, `spell-<part>`), ou il rend `false` et rien ne part. En pseudo-code :

```lua
-- self = le bouton, owner = le cadre plein écran ; button, down = le clic transmis par la touche
if down then
    local x, y = owner:GetMousePosition()            -- 0 à 1 dans l'écran, nil hors de l'écran
    if not x then return false end
    -- centre de la roue : sous le curseur ou au milieu, ramené à l'intérieur de l'écran
    x, y = Centre(x, y)
    self:SetAttribute("ox", x) ; self:SetAttribute("oy", y)
    self:CallMethod("WheelOpen", x, y)               -- l'affichage, hors code sécurisé
    return false                                     -- rien ne part à l'appui
end
self:CallMethod("WheelClose")
local x, y = owner:GetMousePosition()
local ox, oy = self:GetAttribute("ox"), self:GetAttribute("oy")
if not (x and ox) then return false end
local dx, dy = (x - ox) * owner:GetWidth(), (y - oy) * owner:GetHeight()
local distance = math.sqrt(dx * dx + dy * dy)
local sectors = owner:GetAttribute("sectors")        -- 1 à 4
if distance < owner:GetAttribute("dead") then return owner:GetAttribute("center") or false end
local angle = (math.deg(math.atan2(dx, dy)) + 360) % 360      -- 0 = haut, sens des aiguilles
local span = 360 / sectors
local q = math.floor(((angle + span / 2) % 360) / span) + 1   -- le secteur
if owner:GetAttribute("locked" .. q) then return false end    -- objet-totem absent
if distance < owner:GetAttribute("inner") then return "fav" .. q end
local count = owner:GetAttribute("count" .. q)                -- totems de l'élément
return "s" .. q .. "_" .. Part(angle, span, q, count)         -- la part visée
```

- **Attributs posés hors combat** : sur le cadre plein écran, `sectors`, `dead`, `inner`, `count1…4`, `locked1…4`, `center` (vide, ou `recall`), le réglage « sous le curseur », la marge de bord, l'échelle ; sur le bouton, pour chaque part, `type-fav1 = "spell"`, `spell-fav1 = <sort>`, `type-s1_2 = "spell"`, `spell-s1_2 = <sort>`, et `type-recall`, `spell-recall`.
- **Rien ne change en combat** : ni le contenu, ni les favoris, ni la taille, ni la touche. Un changement demandé en combat (rang appris, case cochée) est appliqué à la fin du combat, et la page de réglage le dit.
- **Ce que le code sécurisé ne sait pas faire** : mesurer le temps (l'environnement restreint de Forever n'a pas d'horloge, `RestrictedEnvironment.lua`). Un « appui bref » ne peut donc pas être distingué d'un appui long ; d'où l'option « relâcher au centre = Rappel totémique » plutôt que « appui bref ».
- **Une seule source pour la géométrie** : le même texte Lua sert à l'extrait sécurisé et à l'affichage (qui éclaire la part sous le curseur). Un test les compare sur 360 angles et trois distances, pour un à quatre éléments.
- **Lu, pas vu** : ce mécanisme est lu dans le code du client (`RestrictedFrames.lua:307` pour `GetMousePosition`, `:819` pour `CallMethod`) et deux addons le pratiquent sur Forever ; je ne l'ai pas fait tourner. Voir 4.8.

### 4.6 Le dessin en jeu

Le client de Forever sait tracer des lignes et masquer des textures (`CreateLine`, `SetStartPoint`, `SetThickness`, `CreateMaskTexture`, `AddMaskTexture`, `SetRotation` dans sa documentation d'interface ; QuestCompanion utilise déjà les masques).

- Fond des deux couronnes : anneaux sombres générés par `tools/gen_ui_assets.py` (formes d'interface, pas des images du jeu).
- Séparations entre secteurs et entre parts : lignes fines.
- Arc de couleur de chaque élément : texture d'arc générée, tournée (quatre ouvertures suffisent : 360°, 180°, 120°, 90°).
- Part visée : contour doré tracé en lignes, icône agrandie d'un dixième. Le remplissage plus clair de la maquette viendra si les masques le permettent proprement ; sinon le contour seul.
- Icônes aux coins arrondis par masque. Plaque du nom : la plaque du thème.
- Repli si le rendu déçoit en jeu : les icônes en cercle avec leurs arcs d'élément, sans secteurs dessinés. La géométrie ne change pas.
- Une capture en jeu est montrée pendant la bêta avant toute version finale.

### 4.7 Réglages

Dans l'onglet « Ma classe » (question 3) ; contenu et touche par personnage.

| Clé | Défaut | Libellé français | Libellé anglais |
|---|---|---|---|
| `shamanWheel` | vrai | Roue des totems | Totem wheel |
| (touche) | aucune : la page invite à en choisir une | Touche de la roue | Wheel key |
| `shamanWheelAtCursor` | vrai | Ouvrir la roue sous le curseur | Open the wheel at the cursor |
| `shamanWheelCenter` | « rien » | Relâcher au centre | Releasing at the centre |
| `shamanWheelScale` | 100 % (de 70 à 150) | Taille de la roue | Wheel size |
| `shamanWheelAutoAdd` | vrai | Ajouter seul les nouveaux totems (trois par élément) | Add new totems by itself (three per element) |
| `shamanWheelTotems`, `shamanWheelFavorites` | trois par élément, premier de l'ordre d'utilité | (cases et favori, par élément) | |

La touche se choisit dans cette page (« Changer », « Retirer », conflit signalé, jamais en combat) ou dans le menu Raccourcis du jeu, section Ready2Quest.

### 4.8 À vérifier en jeu dès la première bêta

1. La touche liée transmet bien l'appui **et** le relâchement au bouton.
2. Un totem part en combat, au relâchement, sur la bonne part.
3. Relâcher au centre ne lance rien.
4. La roue ouverte pendant que le bouton droit de la souris tient la caméra : le curseur est-il libre ? Sinon, que faire (rendre la main à la souris à l'ouverture).
5. Les bords et les coins de l'écran.
6. Les deux réglages du jeu « lancer à l'appui de la touche » : sans effet attendu, à constater.
7. Avec OPie installé, sur une autre touche.
8. Un rang appris chez le maître, puis la roue : le nouveau rang part.

### 4.9 Hors première version

Des jeux de totems par situation (solo, donjon) ; l'ordre des totems choisi à la main ; les anneaux imbriqués et le clic sur une part, comme dans OPie ; la manette ; l'Appel des éléments et la Projection totémique dans la roue ; un minuteur sur les parts. Rien de cela n'est fermé : la disposition B laisse la place.

---

## 5. Plan par lots

### Principes communs

- **Données générées.** Un outil `tools/gen_shaman.py` lit les tables du client (téléchargées sur wago.tools ou lues dans un dossier, comme `tools/import_client.py`), écrit `data/forever/shaman.json` (faits dérivés, versionnés, sortie déterministe) et `Ready2Quest/ShamanData.lua` : totems (sort, élément, durée, rangs), enchantements d'arme (identifiant → famille), horions (rangs, base, points par niveau, variance, coefficient), objets-totems et quêtes par camp. `tests/run_tests.py` refuse de tourner si le fichier généré ne suit plus `data/`, comme pour les autres fichiers générés. Quand Blizzard retouche le chamane, on régénère.
- **Noms par le client.** Les noms des sorts, des totems et des objets viennent du jeu (`C_Spell.GetSpellName`, `GetItemInfo`), par identifiant : français, anglais et espagnol sans rien traduire. Seules les phrases de Ready2Quest sont des textes à nous.
- **Rien pour les autres classes.** Les fichiers du chamane sortent dès la première ligne si le joueur n'est pas chamane : pas de table en mémoire, pas d'horloge. Le test de mémoire `r2q_performance.lua` reste vert.
- **Valeurs secrètes.** Toute lecture passe par `ns.Plain` avec l'écriture sûre (`if ns.Plain then v = ns.Plain(v) end`, jamais `ns.Plain and ns.Plain(v) or v`) et par `pcall`. Une valeur illisible veut dire « je ne sais pas », jamais « manquant ».
- **Interface.** Icônes du client par identifiant (aucune image embarquée), couleurs par les jetons `Theme` du socle, aucun glyphe étoile ou coche, contraste mesuré (4,5 pour le texte, 3 pour les titres) avec un test.
- **Textes.** Français et anglais dans le fichier du module, espagnol par `tools/i18n.py` (export, traduction, import, `check`, `fit`). Le test `spanish.lua` vérifie la parité.
- **Tests.** Un module `tests/modules/r2q_shaman.lua`, préfixe `[CHAMANE]`, avec ses propres faux de l'interface du jeu (le harnais n'a ni `GetTotemInfo`, ni `C_PaperDollInfo`, ni `C_Spell`, ni barre de statut), sauvés et remis en fin de module. Avant tout tag : passage sous plusieurs `TEST_SEED` et `TZ=UTC`.
- **Si un addon de totems dédié est chargé**, les rappels en double de Ready2Quest se retirent, comme le module Combat se retire devant DoesItDiePlus (décision à confirmer, question 5).

### Lot 0 : la sonde en jeu

But : lever les inconnues du combat avant d'écrire les lots 2 et 3. Elle part dans la première bêta, avec l'étape R1 de la roue.

- **Commande** : `/r2q diag chamane`. Le rapport s'imprime dans le chat, comme `/r2q diag` aujourd'hui (`Core.lua:1077`), en lignes courtes faites pour une capture d'écran à poster dans `#moderator-only`. Une boîte à copier (brique `ShowCopyLinks` du socle, à adapter à du texte) est possible si tu préfères coller que capturer.
- **Ce qu'elle relève**, hors combat tout de suite, puis d'elle-même 2 s après le début du combat suivant et à sa fin :
  1. `C_Secrets.HasSecretRestrictions()` et l'état des restrictions (`C_RestrictedActions`) ;
  2. pour chaque emplacement de totem : les 7 retours de `GetTotemInfo` (type et secret ou non), `GetTotemTimeLeft`, `C_Secrets.ShouldTotemSlotBeSecret`, et si l'objet durée de `GetTotemDuration` contient des valeurs secrètes ;
  3. `C_Secrets.ShouldTotemSpellBeSecret` pour chaque totem connu ;
  4. le bouclier : `C_Secrets.ShouldSpellAuraBeSecret` et ce que rend `GetPlayerAuraBySpellID` ;
  5. l'arme : `C_PaperDollInfo.GetTemporaryEnchantmentInfo` (main droite et gauche) et `C_Item.GetWeaponEnchantInfo` ;
  6. les recharges : `C_Spell.GetSpellCooldown` du horion et de la Réincarnation, champ par champ ;
  7. le mana : `UnitPower`, `UnitPowerMax`, `C_Secrets.ShouldUnitPowerBeSecret` ;
  8. le journal des événements pendant le combat : `PLAYER_TOTEM_UPDATE` (emplacement), `UNIT_SPELLCAST_SUCCEEDED` du joueur (sorts), `UNIT_SPELLCAST_START` de la cible (ce qui est lisible) ;
  9. la position (`C_Map.GetPlayerMapPosition`), `IsOutdoors`, la vitesse ;
  10. la barre de totems du jeu : le cadre `MultiCastActionBarFrame` existe-t-il, est-il montré, combien d'emplacements actifs (`numActiveSlots`), ce que rendent `GetTotemInfo` (premier retour) et `GetMultiCastTotemSpells` par emplacement, avec le niveau du personnage et les objets-totems en sac ; le cadre natif des totems (`TotemFrame`) est-il montré quand un totem est posé.
- **Ce que tu fais en jeu** (une fois, quelques minutes) : lancer la commande, poser un totem, enchanter l'arme, attaquer une créature, lancer un horion, laisser la créature frapper le totem si possible, finir le combat, capturer le rapport. Si tu as déjà l'Appel des éléments, le lancer une fois en combat.
- **Fichiers** : `Ready2Quest/Shaman.lua` (garde de classe, lectures, sonde). **Réglage** : aucun. **Textes** : aucun (rapport technique en anglais, comme `/r2q diag`). **Tests** : `[CHAMANE] la sonde ne lève aucune erreur quand tout est secret`, `… quand rien n'existe` (fonctions absentes).

### Lot R : la roue des totems

Spécification : section 4. Ne dépend pas de la sonde. Trois étapes, chacune livrable en bêta.

**R1, la preuve en jeu.** Le bouton sécurisé, l'extrait, la touche, la roue dessinée au plus simple (icônes, arcs d'élément, contour de la part visée, plaque du nom), le contenu par défaut. But : répondre aux huit points de 4.8 avant d'habiller quoi que ce soit. La sonde du lot 0 part dans la même bêta.

**R2, la roue réglable.** La page de réglage (cases par élément, favori, touche, taille, sous le curseur ou au centre), l'ajout des nouveaux totems, le totem déjà posé, le secteur grisé quand l'objet-totem manque, les effets en quelques mots, l'espagnol.

**R3, la finition.** Le dessin final des couronnes, l'option « relâcher au centre = Rappel totémique », les textes d'aide, la documentation, la fiche des stores.

**Fichiers**
- nouveaux : `Ready2Quest/ShamanWheel.lua` (cadres sécurisés, extrait, attributs des parts, liaison de la touche, mises à jour reportées à la fin du combat), `Ready2Quest/ShamanWheelView.lua` (dessin, part éclairée, plaque du nom ; jetons `Theme`), `Ready2Quest/Bindings.xml` (entrée `CLICK Ready2QuestTotemWheel:LeftButton` dans le menu Raccourcis), `Ready2Quest/Shaman.lua` et `Ready2Quest/ShamanData.lua` (partagés avec les autres lots : garde de classe, totems par élément, ordre d'utilité, objets-totems, générés par `tools/gen_shaman.py`), `tests/modules/r2q_shaman_wheel.lua` ;
- socle : la capture de touche de QuestCompanion (`QuestCompanion/Bindings.lua` : « Changer », « Retirer », conflit, jamais en combat) passe dans `Libs/Socle` pour servir aux deux addons ; quatre jetons de couleur d'élément dans `Theme.lua` ; la condition d'affichage par classe pour l'onglet « Ma classe » ; puis `tools/sync_socle.py` et les tests des deux addons ;
- textures : anneaux et arcs générés par `tools/gen_ui_assets.py`, ajoutés à la liste des images permises (test de garde) ;
- modifiés : `Ready2Quest.toc`, `OptionsMenu.lua`, `Locales.lua`, `Locales_es.lua` (généré), `tests/run_tests.lua`, `Config.lua`, `README.md`, `CHANGELOG.md`, `docs/TECHNIQUE.md`, `docs/publication/ready2quest.md`.

**Réglages** : tableau de la section 4.7.

**Textes nouveaux** (espagnol par `tools/i18n.py`)

| Clé | Français | Anglais |
|---|---|---|
| `OPT_SHAMAN_WHEEL` | Roue des totems | Totem wheel |
| `OPT_SHAMAN_WHEEL_DESC` | Tiens la touche, vise, relâche : geste court pour le favori, geste long pour choisir. | Hold the key, aim, release: short move for the favourite, long move to choose. |
| `OPT_SHAMAN_WHEEL_KEY` | Touche de la roue | Wheel key |
| `OPT_SHAMAN_WHEEL_CURSOR` | Ouvrir la roue sous le curseur | Open the wheel at the cursor |
| `OPT_SHAMAN_WHEEL_CENTER` | Relâcher au centre | Releasing at the centre |
| `OPT_SHAMAN_WHEEL_CENTER_NONE` | Rien | Nothing |
| `OPT_SHAMAN_WHEEL_SCALE` | Taille de la roue | Wheel size |
| `OPT_SHAMAN_WHEEL_AUTOADD` | Ajouter seul les nouveaux totems (trois par élément) | Add new totems by itself (three per element) |
| `OPT_SHAMAN_WHEEL_FAVORITE` | favori | favourite |
| `OPT_SHAMAN_WHEEL_NARROW` | Plus de quatre totems : les cibles deviennent étroites. | More than four totems: targets get narrow. |
| `SHAMAN_WHEEL_POSED` | déjà posé | already placed |
| `SHAMAN_WHEEL_NOITEM` | %s manquant : quête « %s » | %s missing: quest "%s" |
| `SHAMAN_WHEEL_NONE` | Pas encore de totem : le premier vient au niveau 4. | No totem yet: the first one comes at level 4. |
| `SHAMAN_WHEEL_NEW` | Nouveau totem : %s. L'ajouter à la roue ? | New totem: %s. Add it to the wheel? |
| `SHAMAN_WHEEL_LATER` | Pas pendant un combat : la roue se règle après. | Not in combat: the wheel is set up afterwards. |
| `BIND_SHAMAN_WHEEL` | Roue des totems | Totem wheel |
| `ELEMENT_EARTH`, `ELEMENT_FIRE`, `ELEMENT_WATER`, `ELEMENT_AIR` | Terre, Feu, Eau, Air | Earth, Fire, Water, Air |
| `SHAMAN_FX_<sort>` (21 clés) | l'effet en quelques mots, par exemple « réduit les dégâts physiques subis » | for example "reduces physical damage taken" |

**Tests** (un `Check` par comportement, préfixe `[ROUE]`)
- `géométrie : centre, favori en geste court, totem visé en geste long, pour un, deux, trois et quatre éléments` (balayage de 360 angles) ;
- `un seul élément : la première part est centrée en haut` ;
- `l'extrait sécurisé rend la même part que l'affichage` : l'extrait est exécuté dans le harnais avec de faux cadres (`GetMousePosition`, `GetAttribute`, `GetWidth`), sur les mêmes 360 angles et trois distances ;
- `à l'appui rien ne part ; au relâchement la part visée ; au centre rien, ou le Rappel si l'option est cochée` ;
- `bord de l'écran : même centre pour l'extrait et pour l'affichage` ;
- `contenu par défaut : trois par élément dans l'ordre d'utilité, favori = le premier connu` ;
- `rang le plus haut appris ; totem décoché absent ; favori décoché : le suivant devient favori` ;
- `objet-totem absent : secteur verrouillé, rien ne part, la plaque nomme la quête du camp` ;
- `nouveau totem : entre seul sous trois, proposé au-delà, jamais si le réglage est coupé` ;
- `en combat : aucun attribut posé, la mise à jour attend la fin du combat` ;
- `touche : jamais liée en combat, conflit signalé, retirée proprement` ;
- `autre classe : aucun cadre créé` ;
- `contraste des textes de la plaque et des couleurs d'élément` ;
- `chaque totem des données a son effet en quelques mots, dans les trois langues` ;
- côté socle : `[SOCLE] capture de touche` (reprise des contrôles de QuestCompanion) et `[UI] onglet Ma classe : visible pour chamane et prêtre, absent pour guerrier`.

**Vérification en jeu** : les huit points de la section 4.8, à l'étape R1 ; une capture de la roue dans le jeu à l'étape R3.

**Maquettes avant le code** : la roue est validée (disposition B). Restent la page de réglage de la roue dans l'onglet « Ma classe », et une vue de la roue dessinée avec les seules formes de la section 4.6.

### Lot 1 : le départ, la mort et le horion

Tout ce lot marche hors combat ou reprend une mécanique déjà éprouvée. Il se teste dès le niveau 1 (arme), 4 (totem de terre, horion) et 8 (bouclier).

**C1, objets-totems.** `ns.CLASS_REAGENTS.SHAMAN` (dans `Checks.lua`) reçoit quatre entrées, une par objet (`5175` au niveau 4, `5176` au 10, `5177` au 20, `5178` au 30), minimum 1, avec deux champs nouveaux : `quest` (la quête à nommer, selon le camp) et `bank` (compter aussi la banque pour dire « resté à la banque »). Le check « Réactifs » existant les affiche : pas de nouveau check, pas de nouvelle ligne de réglage.

**C5, Ankh.** Même table : l'entrée de l'Ankh n'est active que si la Réincarnation est apprise (`known = 20608`), et le détail ajoute la recharge quand elle se lit.

**C2, arme enchantée.** Dans `Buffs.lua`, un « buff d'arme » rejoint la liste des buffs suivis : appris la première fois qu'un enchantement de chamane est vu sur l'arme (comme une aura), réclamé ensuite s'il manque, avec les quatre armes dans un groupe exclusif `shaman-weapon` (n'importe laquelle suffit, on réclame la dernière vue). Les pierres à aiguiser et les huiles ne sont pas apprises (elles n'ont pas d'identifiant de chamane). La page des buffs le liste avec sa case, comme les autres : pas de nouveau réglage.

**C4, mort.** Dans `Death.lua`, une ligne au-dessus du verdict quand le joueur est mort et n'a pas encore libéré son esprit, ou vient de le faire : prête, en recharge, ou sans Ankh.

**C3, le horion tue.** Nouveau fichier `Ready2Quest/CombatShock.lua`, chargé après `CombatDeath.lua`.
- Le sort : le plus fort horion direct connu, Terre ou Givre (le Horion de flammes fait surtout des dégâts dans le temps). Dégâts sûrs = (base + points par niveau) × (1 − variance) + coefficient × puissance des sorts de l'école, multipliés par la marge des DoT mortels (90 % par défaut). Talents (Commotion) et marque du Courroux naturel non comptés : l'icône arrive un peu tard plutôt que trop tôt.
- L'icône : au même endroit que le crâne des DoT et l'icône du prêtre, par la même barre de statut invisible (maximum = vie secrète de la cible, valeur = dégâts sûrs). Cachée hors de portée (module Portée) et pendant la recharge commune de 6 s (`isActive`, sinon compte au lancer).
- La partie « fenêtre, barre, rideau » de `CombatDeath.lua` (environ 150 lignes) sort dans un fichier partagé `Ready2Quest/CombatFinisher.lua` ; `CombatDeath.lua` et `CombatShock.lua` ne gardent que leurs données et leurs règles. Les tests du prêtre restent tels quels et doivent rester verts : c'est la garantie de la refonte.
- Limite à dire dans le texte du réglage : une créature insensible à la Nature ne meurt pas d'un Horion de terre.

**Fichiers**
- nouveaux : `tools/gen_shaman.py`, `data/forever/shaman.json`, `Ready2Quest/ShamanData.lua` (généré), `Ready2Quest/Shaman.lua`, `Ready2Quest/CombatFinisher.lua`, `Ready2Quest/CombatShock.lua`, `tests/modules/r2q_shaman.lua` ;
- modifiés : `Checks.lua` (table des réactifs, champs `quest`, `bank`, `known`), `Buffs.lua` (buff d'arme), `Death.lua` (ligne de Réincarnation), `CombatDeath.lua` (allégé), `Combat.lua` (ligne de réglage et textes), `Ready2Quest.toc`, `Locales.lua`, `Locales_es.lua` (généré), `tests/modules/r2q_combat.lua`, `tests/modules/buffs.lua`, `tests/modules/death.lua`, `tests/run_tests.lua` (liste des clés, version), `Config.lua` et `.toc` (version), `CHANGELOG.md`, `README.md`, `docs/TECHNIQUE.md` (section Chamane, faits vérifiés par la sonde), `docs/publication/ready2quest.md` (français et anglais).

**Réglages**

| Clé | Défaut | Où | Libellé français | Libellé anglais |
|---|---|---|---|---|
| `combatShock` | vrai | Combat › DoT mortels, sous la ligne du prêtre | Chamane : horion qui tue | Shaman: shock that kills |

Les objets-totems suivent la case du check « Réactifs », l'arme sa case dans la page des buffs, la Réincarnation le réglage du conseil à la mort. Si l'onglet « Ma classe » existe déjà (question 3), la ligne du horion y va, avec celle du prêtre.

**Textes nouveaux** (espagnol par `tools/i18n.py`)

| Clé | Français | Anglais |
|---|---|---|
| `CHK_TOTEM_QUEST` | %s manquant : quête « %s » (niveau %d) | %s missing: quest "%s" (level %d) |
| `CHK_TOTEM_BANK` | %s resté à la banque | %s left in the bank |
| `CHK_ANKH_CD` | %s : %d (Réincarnation dans %d min) | %s: %d (Reincarnation in %d min) |
| `BUFF_WEAPON_MAIN` | %s (arme) | %s (weapon) |
| `BUFF_WEAPON_OFF` | %s (main gauche) | %s (off hand) |
| `BUFF_WEAPON_SOON` | %s : encore %d min | %s: %d min left |
| `DEATH_SELFREZ_READY` | %s prête : relève-toi ici (%d %% de vie et de mana). | %s ready: rise here (%d%% health and mana). |
| `DEATH_SELFREZ_CD` | %s : encore %d min. | %s: %d min left. |
| `DEATH_SELFREZ_NOITEM` | %s impossible : pas de %s. | %s unavailable: no %s. |
| `OPT_COMBAT_SHOCK` | Chamane : horion qui tue | Shaman: shock that kills |
| `OPT_COMBAT_SHOCK_DESC` | Son icône remplace le crâne quand il achève la cible à coup sûr (sauf créature insensible). | Its icon replaces the skull when it surely finishes the target (unless the creature is immune). |

**Tests** (un `Check` par comportement)
- `[CHAMANE] données générées : 21 totems, 4 objets, 22 enchantements, 17 rangs de horion, fichier à jour avec data/`
- `[CHAMANE] objets-totems : niveau 9 sans totem de feu, rien ; niveau 10, manque et quête du camp ; à la banque, dit « banque »`
- `[CHAMANE] Ankh : pas réclamé tant que la Réincarnation n'est pas apprise ; recharge dans le détail ; recharge illisible, détail sans recharge`
- `[BUFF] arme de chamane : apprise à la première vue, réclamée quand elle manque, une des quatre suffit, une pierre à aiguiser n'est pas apprise, lecture illisible = inconnu`
- `[MORT] Réincarnation : prête, en recharge, sans Ankh ; autre classe, aucune ligne`
- `[COMBAT] horion : rang appris le plus haut, dégâts au bas de la fourchette, niveau plafonné, marge des DoT`
- `[COMBAT] horion : à la place du crâne, caché hors de portée, caché pendant la recharge (isActive, puis compte au lancer de n'importe quel horion)`
- `[COMBAT] Mot de l'ombre : Mort` : les deux contrôles existants, inchangés
- `[CHAMANE] autre classe : aucun fichier du chamane ne crée de table ni d'horloge`
- `[CHAMANE] aucune écriture « Plain and Plain(v) or v »` (le garde-fou existe déjà pour l'aggro, on l'étend)

**Vérification en jeu** (bêta) : check avec et sans totem de terre ; arme enchantée puis annulée (clic droit sur le buff) ; horion sur une créature presque morte, sur une créature pleine de vie, hors de portée, en recharge ; mort avec et sans Ankh à partir du niveau 30 (pas testable avant).

**Maquette** : avant de coder, le rendu HTML du check et de la fenêtre de mort avec les nouvelles lignes (même procédé que `tests/snapshot.py`, qui rend une fenêtre de l'addon en HTML depuis le harnais), pour valider les phrases et leur longueur en français, anglais et espagnol. L'icône du horion reprend l'emplacement déjà validé pour le prêtre.

### Lot 2 : en route

Dépend de la sonde pour C7 et de ta validation d'une maquette pour la rangée d'icônes.

**C6, rappels.** Nouveau fichier `Ready2Quest/ShamanStrip.lua` : une rangée de 1 à 4 icônes, déplaçable, visible seulement quand il y a quelque chose à dire et seulement hors combat (cachée à l'entrée en combat, comme les autres éléments de `ns.COMBAT_UI`), muette en ville (zone de repos).
- Arme : absente, ou moins de 5 min (réglable). Icône de l'enchantement, temps restant.
- Bouclier : tombé. Par défaut, seulement pour le Bouclier d'eau et en donjon pour le Bouclier de foudre (section 2.4) ; réglable.
- Chaque icône a une infobulle d'une ligne. Première version sans clic (simple rappel) ; la version « clic pour relancer » demande un bouton sécurisé et fait l'objet de la question 2.

**C7, Rappel totémique.** Dans la même rangée : après un combat, si au moins un totem reste debout et que tu t'es éloigné (aura d'un totem de buff perdue, ou plus de 30 m parcourus depuis la fin du combat si la position se lit), l'icône du Rappel avec le mana rendu (25 % du coût réel de chaque totem actif, lu par `C_Spell.GetSpellPowerCost`). Elle disparaît quand les totems disparaissent. Avant le niveau 20, rien.

**C9, Loup fantôme**, en option coupée par défaut : icône après 5 s de course à pied, dehors (ou partout avec le talent), du niveau 20 au niveau 40.

**Réglages** : dans l'onglet « Ma classe » de la famille Combat (cinquième et dernier onglet permis par la règle du menu), visible seulement pour les classes qui ont une aide. Il est créé avec la roue (lot R) : condition d'affichage ajoutée au socle (`Libs/Socle/Options.lua`), qui n'en a pas aujourd'hui, puis `tools/sync_socle.py` vers QuestCompanion ; la ligne du prêtre y déménage. Voir la question 3.

| Clé | Défaut | Libellé français | Libellé anglais |
|---|---|---|---|
| `shamanStrip` | vrai | Rappels du chamane | Shaman reminders |
| `shamanStripWeapon` | vrai | Arme enchantée | Weapon imbue |
| `shamanWeaponSoon` | 5 (min) | Prévenir avant la fin | Warn before it ends |
| `shamanStripShield` | « eau et donjon » | Bouclier | Shield |
| `shamanStripRecall` | vrai | Rappel totémique quand tu t'éloignes | Totemic Recall when you walk away |
| `shamanStripWolf` | faux | Loup fantôme en déplacement | Ghost Wolf while travelling |
| `shamanStripPoint` | sous le portrait | (position, par glisser) | |

**Textes** : une dizaine de clés (`OPT_SHAMAN_*`, `SHAMAN_TIP_*`), dont « %s : encore %d min », « Arme sans enchantement », « %s tombé », « %s : +%d mana ».

**Tests** : `[CHAMANE] rangée : rien en combat, rien en ville, rien pour une autre classe`, `… arme : absente, bientôt finie, seuil réglable`, `… bouclier : règle par défaut (eau, donjon), réglage « toujours »`, `… Rappel : mana = quart des coûts, disparaît avec les totems, rien avant le niveau 20`, `… valeurs illisibles : aucune icône plutôt qu'une fausse`, `… contraste des textes mesuré`, `[UI] onglet Ma classe : visible pour chamane et prêtre, absent pour guerrier`, plus les contrôles de réglages des deux addons après la synchronisation du socle.

**Maquettes à valider avant le code** : la rangée d'icônes dans ses trois états (une icône, trois icônes, avec infobulle), à sa place par défaut sous le portrait (à côté du cadre des totems du jeu, s'il s'affiche bien) ; l'onglet « Ma classe » pour un chamane et pour un prêtre. Maquettes HTML réelles, vérifiées par capture, contraste mesuré.

### Lot 3 : les totems en combat (avec le lot 2, ou après)

**C8, alerte « totem détruit ».** Dans `Ready2Quest/ShamanTotems.lua` : un registre tenu à partir des lancers du joueur (`UNIT_SPELLCAST_SUCCEEDED` : quel totem, quel emplacement, quelle durée d'après les données), remis à zéro par le Rappel totémique. Quand `PLAYER_TOTEM_UPDATE` signale un emplacement sans lancer du joueur dans la seconde : si la fin prévue est atteinte, « expiré » ; sinon, « détruit ». Un son du client et une ligne dans la zone des messages d'erreur du jeu (pas de nouvelle fenêtre). Si la sonde montre que l'état des totems se lit en combat, le registre devient un simple secours.

Points que seule la sonde tranche : ce que déclenche un Appel des éléments (un événement par totem, ou un seul), et la durée réelle avec les talents (Épreuve du feu allonge le Totem de Magma).

**Réglages** (onglet « Ma classe »)

| Clé | Défaut | Libellé français | Libellé anglais |
|---|---|---|---|
| `shamanTotemAlert` | vrai | Prévenir quand un totem est détruit | Warn when a totem is destroyed |
| `shamanTotemExpire` | faux | Prévenir aussi quand il expire en combat | Also warn when it expires in combat |
| `shamanTotemSound` | vrai | Avec un son | With a sound |

**Textes** : « %s détruit », « %s expiré » (nom du totem donné par le client).

**Tests** : `[CHAMANE] registre : pose, remplacement du même élément, Rappel, fin naturelle, destruction avant la fin`, `… Appel des éléments : pas de fausse alerte`, `… autre classe ou réglage coupé : aucune écoute d'événement`.

### Après : ce qui attend une décision ou des données

C10 (interruption), C11 (dangers du donjon), C12 (rangs dans la barre de totems) : à rouvrir après la sonde et les deux versions.

### Versions et livraison

- Branche de travail locale, rien de poussé : aucune PR, fusion, tag, publication ni message Discord sans ton accord explicite.
- Une bêta avant chaque version finale ; finale sur ton accord seulement.
- Ordre proposé (question 1) :

| Version | Contenu | Bêtas |
|---|---|---|
| 2.2.0 | lot 0 (sonde) et lot R (roue) | bêta 1 = R1 et la sonde ; bêta 2 = R2 ; bêta 3 = R3 |
| 2.3.0 | lot 1 (objets-totems, arme, Ankh, mort, horion) | bêta 1 = check et mort ; bêta 2 = horion |
| 2.4.0 | lots 2 et 3 (rappels en route, totem détruit), selon la sonde | une bêta par lot |

- Stores et annonces : français et anglais seulement.

---

## 6. Questions

Une à la fois. Seule la première est posée maintenant ; les autres sont listées pour que tu voies où l'on va, avec ma recommandation.

Déjà tranché : voir « Décisions prises » en tête de document.

1. **Tu valides ce plan, avec la roue en premier ?** Soit 2.2.0 = la sonde et la roue, puis 2.3.0 = le check, la mort et le horion, puis 2.4.0 = les rappels. Si oui, je fais les deux maquettes qui restent pour la roue (page de réglage, roue dessinée avec les formes du jeu), puis je code l'étape R1. **Je recommande oui** : la roue est ce que tu as demandé, elle ne dépend d'aucune inconnue du combat, et sa seule incertitude (le code sécurisé en jeu) se lève dès la première bêta.
2. **Rappels en route : simples icônes ou icônes cliquables qui relancent le sort ?** Je recommande les icônes simples d'abord.
3. **Réglages : un onglet « Ma classe » dans Combat** (où la ligne du prêtre déménage), ou des lignes réparties dans les pages existantes ? Je recommande l'onglet : avec la roue, le chamane a assez de réglages pour le justifier.
4. **Bouclier de foudre : rappel coupé en solo par défaut** (conseil des guides), actif en donjon et pour le Bouclier d'eau ? Je recommande oui.
5. **Se retirer devant un addon de totems dédié** (Forever Totems, TotemWatch, Shaman Alert Forever, Kedge's Totem Ring) pour ce qui ferait doublon ? Je recommande oui pour les rappels ; la roue, elle, reste sous ta touche tant que tu ne la coupes pas.
6. **Loup fantôme** : dans la rangée de rappels, coupé par défaut ? Je recommande oui.
7. **Dangers du donjon** (C11) : en faire un sujet à part pour toutes les classes ? Je recommande oui, plus tard.

Reste ouvert, sans urgence : la barre de totems du jeu apparaît-elle plus tard (niveau 20) ? La sonde le dira ; la roue n'en dépend pas.

---

## 7. Risques

| Risque | Effet | Parade |
|---|---|---|
| En combat, le client cache plus que prévu | C8 et l'extension de C6 au combat tombent | la sonde avant d'écrire ; C8 ne s'appuie que sur deux événements non secrets ; ni la roue ni le lot 1 n'en dépendent |
| Blizzard retouche le chamane début 2027 | identifiants, durées, dégâts faux | données générées par outil ; test qui échoue si le fichier ne suit plus `data/` |
| Le horion annoncé ne tue pas | le joueur perd confiance dans l'icône | bas de fourchette, marge de 90 %, talents ignorés ; limite des créatures insensibles écrite dans le réglage |
| La refonte de l'icône du prêtre casse l'existant | régression sur une fonction livrée | tests du prêtre inchangés ; bêta avec vérification par un prêtre |
| Rappels trop bavards | l'addon agace | hors combat seulement, muets en ville, Bouclier de foudre coupé en solo, chaque rappel réglable |
| Doublon avec un addon de totems | deux alertes pour la même chose | retrait automatique (question 5) |
| Lignes de réglage du chamane visibles par toutes les classes | menu encombré | onglet « Ma classe » visible selon la classe, créé avec la roue (lot R) |
| Le harnais de test n'a pas les faux nécessaires | tests longs à écrire | faux locaux au module, comme `r2q_combat.lua` le fait déjà |
| Sources des besoins (2.4) incomplètes | priorités mal jugées | ce sont tes retours de chamane qui feront foi dès la première bêta |
| La roue ne lance pas en combat sur Forever, ou la touche ne transmet pas le relâchement | la fonction principale tombe | principe lu dans le code du client et déjà employé par OPie et Kedge's Totem Ring sur Forever ; premier essai en jeu avant tout habillage ; l'extrait sécurisé est testé hors jeu contre l'affichage |
| Le rendu des secteurs en jeu s'écarte de la maquette | roue moins lisible que promis | formes générées et masques ; capture en bêta avant la finale ; repli sur des icônes en cercle avec arcs d'élément |
| La roue refait un addon qui existe (Kedge's Totem Ring) | travail pour peu de gain | dit dès le plan ; la valeur propre est le remplissage automatique, l'état des totems et l'intégration ; c'est ta décision |
| Un élément lu dans le code du client n'existe pas à l'écran (la barre de totems l'a montré) | une recommandation bâtie sur du vide | chaque appui sur l'interface du jeu est marqué « lu, pas vu » ; la sonde et tes constats passent avant le code ; aucune fonction du lot 1 ne s'appuie sur la barre ou sur le cadre des totems |

---

## 8. Sources

**Données du client**
- wago.tools, tables du build 1.60.1.70753 : `https://wago.tools/db2/<Table>/csv?build=1.60.1.70753` (liste des tables en tête de [`DONNEES-CLIENT.md`](DONNEES-CLIENT.md)).
- Code d'interface de Blizzard pour Forever : `https://github.com/Gethe/wow-ui-source/tree/forever` (commit `d9c22e3`, 1.60.1.71139). Fichiers cités : `Interface/AddOns/Blizzard_APIDocumentationGenerated/TotemDocumentation.lua`, `SecretPredicatesDocumentation.lua`, `SecretPredicateAPIDocumentation.lua`, `PaperDollInfoDocumentation.lua`, `ItemDocumentation.lua`, `SpellSharedDocumentation.lua`, `SpellDocumentation.lua`, `UnitAuraDocumentation.lua`, `UnitDocumentation.lua`, `SpellBookDocumentation.lua`, `LuaDurationObjectAPIDocumentation.lua`, `SimpleStatusBarAPIDocumentation.lua`, `DurationTextBindingObjectAPIDocumentation.lua`, `RestrictedActionsConstantsDocumentation.lua` ; `Blizzard_UnitFrame/Mainline/TotemFrame.lua`, `Blizzard_UnitFrame/Blizzard_UnitFrame.toc` ; `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.lua`, `Blizzard_ActionBar/Blizzard_ActionBar.toc` ; `Blizzard_FrameXMLBase/Constants.lua` ; `Blizzard_BuffFrame/BuffFrame.lua` ; `Blizzard_Deprecated/Shared/Deprecated_12_1_0.lua` ; `Blizzard_StaticPopup_Game/GameDialogDefs.lua`.

**Documentation communautaire** (relevée par recherche déléguée)
- https://warcraft.wiki.gg/wiki/API_GetTotemInfo, https://warcraft.wiki.gg/wiki/PLAYER_TOTEM_UPDATE, https://warcraft.wiki.gg/wiki/API_DestroyTotem, https://warcraft.wiki.gg/wiki/API_GetWeaponEnchantInfo, https://warcraft.wiki.gg/wiki/API_C_PaperDollInfo.GetTemporaryEnchantmentInfo, https://warcraft.wiki.gg/wiki/Secret_Values, https://warcraft.wiki.gg/wiki/API_C_Spell.GetSpellCooldown, https://warcraft.wiki.gg/wiki/SecureActionButtonTemplate

**Blizzard**
- « World of Warcraft: Forever Class Deep Dives — Mage and Shaman », https://worldofwarcraft.blizzard.com/news/24302097 (7 octobre ; citations partielles). Une contradiction avec les tables : l'article présente l'Appel des esprits comme le deuxième jeu de totems et l'Appel des ancêtres comme le troisième ; dans le build, c'est l'inverse (ancêtres au niveau 30, esprits au niveau 40). Les tables font foi.

**Guides**
- https://www.warcrafttavern.com/wow-classic/guides/shaman-leveling-guide/, https://www.warcrafttavern.com/wow-classic/guides/shaman, https://www.warcrafttavern.com/forever/guides/dwarf-shaman-totem-quests/
- https://noobtoboss.com/?p=3454, https://wow.allakhazam.com/wiki/Totems_(WoW), https://warcraft.wiki.gg/wiki/Totemic_Mastery, https://warcraft.wiki.gg/wiki/Ankh
- https://www.icy-veins.com/wow-classic/elemental-shaman-dps-pve-spell-summary, https://www.icy-veins.com/wow-classic/restoration-shaman-healer-pve-spell-summary
- https://playhub.com/blog/wow-forever/shaman-class-guide-447976
- https://www.icy-veins.com/wow-forever/news/shaman-adjustments-are-coming-in-early-2027-wow-forever/ (page refusée à la lecture : seul le titre est connu)

**Addons**
- https://www.curseforge.com/wow/addons/forever-totems, https://www.curseforge.com/wow/addons/shaman-alert-forever, https://www.curseforge.com/wow/addons/totemwatch, https://www.curseforge.com/wow/addons/totem-bars, https://www.curseforge.com/wow/addons/windutotemmacro, https://www.curseforge.com/wow/addons/alchemy-shamantotemtimers
- https://www.curseforge.com/wow/addons/totemtimers-classic, https://www.curseforge.com/wow/addons/yatabar, https://www.curseforge.com/wow/addons/totemic, https://www.curseforge.com/wow/addons/totemtwisttimer, https://www.curseforge.com/wow/addons/totemstomper

**Barre de totems du jeu** (recherche du 2026-11-30, après ton retour)
- Fiches d'addons qui la citent pour Forever : https://www.curseforge.com/wow/addons/forever-totems (« the game's own totem bar »), https://www.curseforge.com/wow/addons/alchemy-shamantotemtimers (« your native Totem Bar »), https://www.curseforge.com/wow/addons/totemwatch (« sets up the game's totem bar for you »). Aucune ne donne de niveau.
- https://www.warcrafttavern.com/forever/guides/shaman-leveling/ : au niveau 20, l'Appel des éléments permet « to save a preset of four totems and place them all down at the same time with one button » ; le guide ne parle pas de barre.
- https://warcraft.wiki.gg/wiki/Totem_Bar (Wrath, lu par résumé) : barre à quatre boutons, le sort d'ensemble s'y ajoutant au niveau 30.
- Code : `Blizzard_ActionBar/Shared/MultiCastActionBarFrame.xml` et `.lua`, `Blizzard_EditMode/Camelot/EditModeManagerOverrides.lua`, `Blizzard_EditMode/Mainline/EditModeManagerOverrides.lua`, `Blizzard_FrameXML/Bindings_Camelot.xml`, `Blizzard_FrameXML/SecureTemplates.lua` ; libellés dans la table `GlobalStrings` (`HUD_EDIT_MODE_TOTEM_ACTION_BAR_LABEL` = « Barre de totems »).
- Ton constat en jeu : pas de barre sur ton chamane. Il passe avant tout le reste.

**Roue et menus radiaux** (recherche du 2026-11-30)
- OPie : https://www.townlong-yak.com/addons/opie, guide https://www.townlong-yak.com/addons/opie/guide (« you can choose whether a ring opens at screen center or at the mouse pointer », « it is best not to include more than 8 slices »), problèmes connus https://www.townlong-yak.com/addons/opie/issues (entrées [Forever]), https://www.curseforge.com/wow/addons/opie (versions de jeu dont 1.60.1, « All Rights Reserved »).
- Kedge's Totem Ring : https://www.curseforge.com/wow/addons/kedges-totem-ring. Autres menus radiaux cités pour Forever, non ouverts : https://www.curseforge.com/wow/addons/forever-magic-wheel, https://www.curseforge.com/wow/addons/ability-wheel, https://www.curseforge.com/wow/addons/rl-radial-menu.
- Code du client pour la faisabilité : `Blizzard_FrameXML/SecureTemplates.lua` (`SecureActionButton_OnClick`, `useOnKeyDown`), `Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua` (`SecureHandlerWrapScript`, `Wrapped_Click`), `RestrictedFrames.lua` (`GetMousePosition`, `CallMethod`, `SetAttribute`), `RestrictedEnvironment.lua` (fonctions mathématiques disponibles).

**Contradictions entre sources, tranchées par les tables**
- Recharge de la Réincarnation : 30 min (Icy Veins, Warcraft Tavern, pour Classic) contre 3600 s dans le build.
- Rayon des totems : 20 m (Allakhazam), 20 à 30 m (noobtoboss), 30 m dans le build.
- Addons : Forever Totems et TotemBars disent que les données des totems sont cachées en combat ; TotemWatch dit que ses minuteurs marchent « fully in combat ». Aucun n'explique sa méthode. La sonde tranchera.

**Non lu ou non trouvé** : Totemus, ShamanFriend, Call of Elements, les paquets WeakAuras ; les commentaires d'utilisateurs ; Wago ; la correspondance donjon par donjon des totems.
