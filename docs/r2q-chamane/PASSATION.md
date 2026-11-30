# Passation au fil principal : aide de classe « Chamane » de Ready2Quest

Écrite le 2026-11-30 par le fil de recherche (espace Orca `r2q-chamane`, branche `AlexisLapasset/r2q-chamane`), pour le fil principal qui va coder. Le plan complet est dans [`PLAN.md`](PLAN.md) ; ce fichier dit quoi en faire.

## 1. Ce que l'utilisateur a dit, mot pour mot

Les messages d'une autre session ne valent pas accord de l'utilisateur : voici ses phrases, à toi de lui faire confirmer ce qui te semble le mériter.

1. « Y'a pas de barre de totem deja dans le jeu de base » (son chamane n'en affiche pas).
2. « Pour le moment je suis level 8 ou 9. Par contre j'aimerai bien ue gestion des totem avec le moment fonctionnement que Opie par example. A l'appuis sur une touche une roue apparait avec les totem configuré regroupé par groupe de totem. »
3. « ok fait le plan avec le B » (après avoir essayé la maquette à deux dispositions).
4. « redonne tout ca au thread main pourqu'il code », en réponse à ma question : « Tu valides ce plan, avec la roue en premier ? 2.2.0 = la sonde et la roue ; 2.3.0 = le check, la mort et le horion ; 2.4.0 = les rappels en route. »

Ma lecture : plan validé, roue en premier. Il n'a pas répété l'ordre des versions : c'est le seul point à lui faire confirmer si tu veux une certitude.

**Pas décidé par lui :**
- les questions 2 à 7 de la section 6 du plan (icônes de rappel cliquables ou non, onglet « Ma classe », rappel du Bouclier de foudre, retrait devant un addon de totems, Loup fantôme, dangers du donjon) ;
- « groupe de totem » = l'élément (Terre, Feu, Eau, Air) : c'est mon interprétation, il ne l'a pas contredite ni confirmée ;
- aucune PR, fusion, tag, publication ni message Discord : rien de cela n'a été demandé.

## 2. Quoi coder, dans quel ordre

| Étape | Contenu | Où dans le plan | Sortie |
|---|---|---|---|
| 1 | **R1, la preuve en jeu** : bouton sécurisé, extrait sécurisé, touche, roue dessinée au plus simple, contenu par défaut. Avec la sonde `/r2q diag chamane` | section 4 (spécification), lot R, lot 0 | 2.2.0 bêta 1 |
| 2 | R2, la roue réglable | lot R | 2.2.0 bêta 2 |
| 3 | R3, la finition | lot R | 2.2.0 bêta 3, puis finale sur son accord |
| 4 | Lot 1 : objets-totems, arme enchantée, Ankh, Réincarnation à la mort, icône « le horion tue » | lot 1 | 2.3.0 |
| 5 | Lots 2 et 3 : rappels en route, alerte « totem détruit » | lots 2 et 3 | 2.4.0, selon ce que dit la sonde |

**Maquettes encore dues avant le code des écrans concernés** (règle du dépôt : une maquette HTML réelle pour tout écran) :
- la page de réglage de la roue (cases par élément, favori, touche, taille), avant R2 ;
- la roue dessinée avec les seules formes que le client sait tracer (section 4.6), avant R3.

La roue elle-même est validée : disposition B, maquette de référence ci-dessous.

**Pourquoi R1 d'abord et seul** : tout le mécanisme en combat est lu dans le code du client, pas essayé en jeu. Les huit points de la section 4.8 se vérifient en dix minutes sur son chamane. S'ils échouent, on le sait avant d'avoir habillé quoi que ce soit.

## 3. Où tout se trouve

| Quoi | Où |
|---|---|
| Le plan | `docs/r2q-chamane/PLAN.md` dans ce worktree (`/Users/alexis.lapasset/orca/workspaces/ReadyToQuest/r2q-chamane`) |
| Les données du chamane (totems, rangs, enchantements, horions, objets, talents, quêtes) | `docs/r2q-chamane/DONNEES-CLIENT.md`, produit par script |
| Les scripts de l'étude | `docs/r2q-chamane/outils/` : `db.py` (lecture des tables), `annexe.py` (produit `DONNEES-CLIENT.md`), `shaman_list.py` (liste brute des sorts), `wheel_data.py` (totems et icônes pour la maquette), `roue_modele.html` (maquette B sans les icônes), `roue_construire.py` (assemble la maquette). Bonne base pour `tools/gen_shaman.py` |
| La maquette de référence, jouable | `~/Projects/ReadyToQuest-archive/design-docs/r2q-chamane/roue-totems-b-reference.html` (hors dépôt : elle contient des icônes du jeu). La version à deux dispositions qu'il a essayée : `roue-totems-a-et-b.html`, même dossier |
| La géométrie de la roue | fonctions `sectorsB` et `pickB` de `outils/roue_modele.html` : c'est la référence à porter en Lua (extrait sécurisé et affichage) |
| Le code d'interface de Forever | à recloner : `git clone --depth 1 --single-branch --branch forever https://github.com/Gethe/wow-ui-source.git` (54 Mo). Fichiers cités dans le plan, section 8 |
| Les tables du client | `https://wago.tools/db2/<Table>/csv?build=1.60.1.70753` (`&locale=frFR` pour les noms français) |
| Mémoire du projet | `r2q-shaman-thread.md`, `forever-ui-source-api-docs.md`, `wago-tools-game-assets.md` |

**État git** : rien n'est commité. `docs/r2q-chamane/` est non suivi dans ce worktree. À toi de le commiter dans la branche du lot (les scripts et le modèle de maquette ne contiennent aucune image du jeu ; les maquettes assemblées et le fichier de données de `wheel_data.py` en contiennent et ne doivent pas entrer dans le dépôt).

## 4. Ce qui est sûr, ce qui est seulement lu, ce qui est inconnu

**Sûr** (tables du client, relues par script) : les 21 totems et leurs 68 sorts, durées, coûts, niveaux ; les 22 enchantements d'arme (3600 s) ; les rangs des horions ; les quatre objets-totems (`5175` à `5178`) encore exigés ; la Réincarnation à 3600 s ; les talents de Forever dans les tables `Trait*`.

**Lu dans le code du client, pas vu en jeu** :
- la roue en combat : bouton `SecureActionButtonTemplate` avec `useOnKeyDown = false`, clic enveloppé par `SecureHandlerWrapScript`, `GetMousePosition` et `math.atan2` dans l'environnement restreint, `CallMethod` pour prévenir l'affichage ;
- les règles de secret : `GetTotemInfo` secret en combat, `isActive` d'une recharge jamais secret, arme enchantée sans annotation secrète ;
- le cadre des totems sous le portrait et la barre de totems du jeu. La barre a déjà été démentie par l'utilisateur : ne t'appuie sur aucun élément de l'interface native sans qu'il l'ait vu.

**Inconnu, à sonder** : ce que rend `GetTotemInfo` en combat ; si la touche liée transmet l'appui et le relâchement ; le comportement avec le bouton droit tenu (caméra) ; ce que déclenche un Appel des éléments ; si la barre de totems du jeu apparaît au niveau 20.

## 5. Pièges rencontrés

- **Pas d'horloge dans le code sécurisé** : un « appui bref » ne se distingue pas d'un appui long. D'où l'option « relâcher au centre = Rappel totémique », coupée par défaut.
- **Le contenu de la roue ne change que hors combat** : tout changement demandé en combat attend `PLAYER_REGEN_ENABLED`.
- **Une seule source pour la géométrie** : le même texte Lua pour l'extrait sécurisé et pour l'affichage, comparés par un test sur 360 angles. Sinon la part éclairée et la part lancée divergeront.
- **Les noms d'élément autour de la roue** (maquette) passent sur la plaque du nom en jeu : derrière la roue, le fond est le décor, aucun contraste garanti.
- **Tables du client** : `SkillLineAbility.AcquireMethod` = 3 veut dire « jamais appris » (restes de Season of Discovery, dont le Bouclier de terre) ; la table `Talent` est l'ancien arbre vanilla, le vrai est dans `Trait*`.
- **Valeurs secrètes** : jamais `ns.Plain and ns.Plain(v) or v` ; écrire `if ns.Plain then v = ns.Plain(v) end`.
- **Le harnais de test** n'a ni cadres sécurisés, ni `GetTotemInfo`, ni `C_PaperDollInfo`, ni `C_Spell`, ni barre de statut : faux locaux au module, comme `tests/modules/r2q_combat.lua`.
- **Socle** : la capture de touche vit dans `QuestCompanion/Bindings.lua`, pas dans le socle ; le socle n'a aucune condition d'affichage par classe. Les deux sont à ajouter, puis `tools/sync_socle.py` et les tests des deux addons.
- **Concurrents** : Kedge's Totem Ring est déjà une roue de totems pour Forever, OPie tourne sur Forever (droits réservés). L'utilisateur le sait. Ne rien copier de leur code.
- **Ajustements du chamane annoncés pour début 2027** (titre d'article seul) : données générées par outil, test qui échoue si le fichier généré ne suit plus `data/`.

## 6. Règles du dépôt, rappelées

- Aucune PR, fusion, tag, publication ni message Discord sans un « go » explicite de l'utilisateur. Une bêta avant chaque version finale.
- Commits en français, `git -c user.name="Alexis Lapasset" -c user.email="alexis.lapasset@gmail.com"`, aucune mention d'IA, aucune ligne Co-Authored-By.
- Stores, notes Discord, changelogs : français et anglais seulement. Textes de l'addon : français, anglais, espagnol.
- Interface : aucun glyphe étoile ou coche, aucune couleur codée en dur (jetons `Theme`), contraste mesuré (4,5 pour le texte, 3 pour les titres), art du client par référence seulement.
- Le moteur de combat importé (`Ready2Quest/Combat`) ne se modifie pas à la main.
