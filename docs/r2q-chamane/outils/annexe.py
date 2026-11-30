"""Génère l'annexe de données du plan Chamane (Markdown) depuis les tables du client.

Usage : python3 -I annexe.py <dossier CSV enUS> <dossier CSV localisés> <fichier de sortie>
"""
import csv
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import db  # noqa: E402

LOC = sys.argv[2]
OUT = sys.argv[3]


def names(locale):
    with open(os.path.join(LOC, "SpellName_%s.csv" % locale), encoding="utf-8", newline="") as handle:
        return {int(r["ID"]): r["Name_lang"] for r in csv.DictReader(handle)}


FR = names("frFR")
ES = names("esES")
with open(os.path.join(LOC, "ItemSparse_frFR.csv"), encoding="utf-8", newline="") as handle:
    ITEM_FR = {int(r["ID"]): r["Display_lang"] for r in csv.DictReader(handle)}

SHAMAN_LINES = (373, 374, 375)
sla = {}
for row in db.SLA:
    if int(row["SkillLine"]) in SHAMAN_LINES:
        sla[int(row["Spell"])] = row
LEARNED = {s for s, r in sla.items() if r["AcquireMethod"] != "3"}


def lvl(spell):
    base, spell_level, _ = db.level(spell)
    return spell_level or base


def ranks(name):
    out = [s for s in LEARNED if db.NAME.get(s) == name and lvl(s) > 0 or (s in LEARNED and db.NAME.get(s) == name)]
    return sorted(set(out), key=lambda s: (lvl(s), s))


def fr(spell):
    return FR.get(spell) or db.NAME.get(spell, "?")


def secs(ms):
    s = ms / 1000.0
    if s >= 60 and abs(s / 60 - round(s / 60)) < 1e-6:
        return "%d min" % round(s / 60)
    return db.nice(s) + " s"


def cooldown(spell):
    row = db.first(db.COOLDOWNS, spell)
    if not row:
        return "", 1.5
    rec = max(int(row["RecoveryTime"]), int(row["CategoryRecoveryTime"]))
    gcd = int(row["StartRecoveryTime"]) / 1000.0
    return (secs(rec) if rec else ""), gcd


def cost(spell):
    lst = db.POWER.get(spell)
    if not lst:
        return "—"
    row = lst[0]
    mana, pct = int(row["ManaCost"]), db.fnum(row["PowerCostPct"])
    if mana:
        return "%d" % mana
    if pct:
        return "%s %% base" % db.nice(pct)
    return "0"


L = []
P = L.append
P("# Chamane sur WoW Forever : données du client")
P("")
P("Annexe de `PLAN.md`. Tables du client, build **1.60.1.70753**, lues sur wago.tools")
P("(`https://wago.tools/db2/<Table>/csv?build=1.60.1.70753`, noms français avec `&locale=frFR`).")
P("Tables croisées : SpellName, Spell, SpellLevels, SpellMisc, SpellDuration, SpellRange, SpellPower, SpellCooldowns,")
P("SpellCategories, SpellEffect, SpellRadius, SpellReagents, SpellTotems, TotemCategory, SummonProperties,")
P("SpellAuraOptions, SpellItemEnchantment, SkillLineAbility, ItemSparse, TraitTree/TraitNode/TraitDefinition.")
P("Les tableaux sont produits par script (jointure des CSV), pas recopiés à la main. Seuls les sorts que le chamane")
P("apprend vraiment sont listés (`SkillLineAbility.AcquireMethod` ≠ 3 ; 3 = « jamais appris », restes des runes de")
P("Season of Discovery).")
P("")

# ---------------------------------------------------------------- totems
SLOT = {1: "Feu", 2: "Terre", 3: "Eau", 4: "Air"}
ORDER = {2: 0, 1: 1, 3: 2, 4: 3}
totem_slot = {}
for spell in LEARNED:
    for e in db.EFFECTS.get(spell, []):
        if int(e["Effect"]) == 28:
            sp = db.SUMMONPROP.get(int(e["EffectMiscValue_1"]))
            if sp and int(sp["Slot"]) in SLOT and int(sp["Title"]) == 4:
                totem_slot[spell] = int(sp["Slot"])
by_name = {}
for spell in totem_slot:
    by_name.setdefault(db.NAME[spell], []).append(spell)


def totem_effect(spell):
    """Ce que fait le totem : sorts cités par la description (aura, rayon, période)."""
    desc = db.describe(spell)
    refs = []
    for x in re.findall(r"\$(\d+)[a-zA-Z]", desc):
        if int(x) not in refs:
            refs.append(int(x))
    parts = []
    for r in refs:
        for e in db.EFFECTS.get(r, []):
            eff, aura = int(e["Effect"]), int(e["EffectAura"])
            rad = int(e["EffectRadiusIndex_0"] or 0) or int(e["EffectRadiusIndex_1"] or 0)
            radius = db.nice(db.RADIUS[rad]["Radius"]) + " m" if rad in db.RADIUS else ""
            per = int(e["EffectAuraPeriod"] or 0)
            if eff in (35, 65):
                kind = "aura de groupe" if eff == 35 else "aura de groupe ou raid"
                parts.append("%s `%d` (%s%s)" % (kind, r, radius, (", toutes les %s" % secs(per)) if per else ""))
            elif eff in (2, 38, 108, 63) and radius:
                parts.append("impulsion `%d` (%s)" % (r, radius))
            elif eff == 6 and aura == 23 and per:
                parts.append("toutes les %s" % secs(per))
            elif eff == 6 and aura == 33 and radius:
                parts.append("ralentit `%d` (%s)" % (r, radius))
            elif eff == 2 and not radius:
                parts.append("attaque `%d` (portée %s)" % (r, db.range_text(r)))
            elif eff == 6 and aura == 96:
                parts.append("détourne un sort")
    seen, out = set(), []
    for p in parts:
        key = p.split("(")[0]
        if key not in seen:
            seen.add(key)
            out.append(p)
    return " ; ".join(out) or "—"


P("## 1. Totems")
P("")
P("Emplacements du client : Feu = 1, Terre = 2, Eau = 3, Air = 4 (`SummonProperties.Slot`, constantes `FIRE_TOTEM_SLOT`…")
P("de `Blizzard_FrameXMLBase/Constants.lua`). Tous les totems ont un temps de recharge global de **1 s** sauf mention.")
P("Chaque sort exige l'objet-totem de son élément dans les sacs (`SpellTotems.RequiredTotemCategoryID`).")
P("")
P("| Élément | Totem (frFR) | Nom anglais | Rangs : sort@niveau | Durée | Mana (rang 1 → max) | Recharge | Effet (sorts liés) |")
P("|---|---|---|---|---|---|---|---|")
n_totems = 0
for name in sorted(by_name, key=lambda n: (ORDER[totem_slot[by_name[n][0]]], min(lvl(s) for s in by_name[n]))):
    spells = sorted(by_name[name], key=lambda s: (lvl(s), s))
    n_totems += 1
    first, last = spells[0], spells[-1]
    d1, d2 = db.duration_text(first), db.duration_text(last)
    dur = d1 if d1 == d2 else "%s → %s" % (d1, d2)
    c1, c2 = cost(first), cost(last)
    mana = c1 if c1 == c2 else "%s → %s" % (c1, c2)
    cd, gcd = cooldown(first)
    cdtext = cd or "—"
    if abs(gcd - 1.0) > 1e-6:
        cdtext += " (GCD %s s)" % db.nice(gcd)
    talent = " (talent)" if lvl(first) <= 1 else ""
    P("| %s | %s%s | %s | %s | %s | %s | %s | %s |" % (
        SLOT[totem_slot[first]], fr(first), talent, name,
        ", ".join("`%d`@%d" % (s, lvl(s)) for s in spells), dur, mana, cdtext, totem_effect(last)))
P("")
P("%d totems, %d sorts. Absents de Forever par rapport à vanilla : Totem Nova de feu (remplacé par le sort Nova de feu)," % (n_totems, len(totem_slot)))
P("Totem de Tranquillité de l'air (sort `25908` sans nom dans la table).")
P("")

# ---------------------------------------------------------------- sorts liés aux totems
P("## 2. Sorts qui pilotent les totems (ajouts de Forever)")
P("")
P("| Sort (frFR) | Nom anglais | Sort | Niveau | Incantation | Coût | Recharge | Ce qu'il fait |")
P("|---|---|---|---|---|---|---|---|")
for spell, what in (
    (66842, "pose jusqu'à 4 totems choisis dans la barre de totems"),
    (66843, "idem, deuxième jeu de totems"),
    (66844, "idem, troisième jeu de totems"),
    (36936, "détruit les totems et rend 25 % du mana de chacun (`SpellEffect` valeur 25)"),
    (437009, "déplace les totems actifs à l'endroit visé (portée 30 m)"),
):
    cd, gcd = cooldown(spell)
    P("| %s | %s | `%d` | %d | %s | %s | %s | %s |" % (fr(spell), db.NAME[spell], spell, lvl(spell), db.cast_text(spell), cost(spell), cd or "—", what))
fn = ranks("Fire Nova")
P("| %s | Fire Nova | %s | %d | instantané | %s → %s | %s | dégâts de Feu autour du totem de feu actif (rayon 10 m, sort `408428` au rang 5) |" % (
    fr(fn[0]), ", ".join("`%d`@%d" % (s, lvl(s)) for s in fn), lvl(fn[0]), cost(fn[0]), cost(fn[-1]), cooldown(fn[0])[0]))
P("")

# ---------------------------------------------------------------- armes
P("## 3. Armes enchantées")
P("")
P("Effet `360` (nouveau sur Forever) avec l'identifiant d'enchantement en `EffectMiscValue_0` ; `SpellItemEnchantment.Duration` =")
P("**3600 s** pour tous les rangs, et les descriptions disent « Lasts for 60 minutes ».")
P("")
P("| Arme (frFR) | Nom anglais | Rangs : sort@niveau → enchantement | Mana (rang 1 → max) | Icône |")
P("|---|---|---|---|---|")
for name in ("Rockbiter Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Windfury Weapon"):
    spells = ranks(name)
    cells = []
    icon = 0
    for s in spells:
        for e in db.EFFECTS.get(s, []):
            if int(e["Effect"]) in (53, 54, 360):
                en = db.ENCHANT.get(int(e["EffectMiscValue_0"]))
                icon = int(en["IconFileDataID"]) if en else 0
                cells.append("`%d`@%d → %s" % (s, lvl(s), e["EffectMiscValue_0"]))
    P("| %s | %s | %s | %s → %s | %d |" % (fr(spells[0]), name, ", ".join(cells), cost(spells[0]), cost(spells[-1]), icon))
P("")

# ---------------------------------------------------------------- boucliers
P("## 4. Boucliers")
P("")
P("| Bouclier (frFR) | Nom anglais | Rangs : sort@niveau | Charges | Durée | Mana (rang 1 → max) | Origine |")
P("|---|---|---|---|---|---|---|")
ls = [s for s in ranks("Lightning Shield") if db.duration_ms(s) and db.duration_ms(s)[0] > 0]
ao = db.first(db.AURAOPT, ls[0])
P("| %s | Lightning Shield | %s | %s | %s | %s → %s | maître de classe |" % (
    fr(ls[0]), ", ".join("`%d`@%d" % (s, lvl(s)) for s in ls), ao["ProcCharges"], db.duration_text(ls[0]), cost(ls[0]), cost(ls[-1])))
ws = 408510
ao = db.first(db.AURAOPT, ws)
P("| %s | Water Shield | `%d` | %s | %s | %s | talent Restauration (10 points) |" % (fr(ws), ws, ao["ProcCharges"], db.duration_text(ws), cost(ws)))
P("")
P("Bouclier de terre (`408514`) : `AcquireMethod` 3 et absent de l'arbre de talents, donc pas sur Forever.")
P("")

# ---------------------------------------------------------------- horions
P("## 5. Horions (dégâts, pour une icône « le horion tue »)")
P("")
P("Recharge commune de 6 s (catégorie 19), portée 20 m, instantanés. Dégâts = base + points par niveau × (niveaux au-dessus")
P("du niveau du rang, plafonnés au niveau maximum du rang), variance en ± autour de la base, + coefficient × puissance des sorts.")
P("")
P("| Horion (frFR) | Rang | Sort | Niveau (max) | Mana | Base | + par niveau | Variance | Coefficient |")
P("|---|---|---|---|---|---|---|---|---|")
for name in ("Earth Shock", "Flame Shock", "Frost Shock"):
    for i, s in enumerate(ranks(name)):
        base_level, spell_level, max_level = db.level(s)
        for e in db.EFFECTS.get(s, []):
            if int(e["Effect"]) == 2:
                P("| %s | %d | `%d` | %d (%d) | %s | %s | %s | %s | %s |" % (
                    fr(s), i + 1, s, spell_level or base_level, max_level, cost(s), db.nice(e["EffectBasePointsF"]),
                    db.nice(e["EffectRealPointsPerLevel"]), db.nice(e["Variance"]), db.nice(e["EffectBonusCoefficient"])))
P("")

# ---------------------------------------------------------------- autres sorts
P("## 6. Autres sorts utiles au plan")
P("")
P("| Sort (frFR) | Nom anglais | Rangs : sort@niveau | Incantation | Coût | Recharge | Durée | Portée | Réactif |")
P("|---|---|---|---|---|---|---|---|---|")
for name in ("Reincarnation", "Ghost Wolf", "Astral Recall", "Purge", "Cure Poison", "Cure Disease", "Water Breathing",
             "Water Walking", "Far Sight", "Ancestral Spirit", "Lava Burst", "Riptide", "Stormstrike", "Chain Lightning",
             "Lightning Bolt", "Healing Wave", "Lesser Healing Wave", "Chain Heal"):
    spells = [s for s in ranks(name) if cost(s) != "—" or name in ("Reincarnation",)]
    if name == "Reincarnation":
        spells = [20608]
    if not spells:
        continue
    first = spells[0]
    cd, _ = cooldown(first)
    reag = db.reagents_text(first)
    reag = re.sub(r"\[objet (\d+)\]", lambda m: "(objet `%s`)" % m.group(1), reag) if reag else "—"
    P("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
        fr(first), name, ", ".join("`%d`@%d" % (s, lvl(s)) for s in spells), db.cast_text(first),
        (cost(first) if len(spells) == 1 or cost(first) == cost(spells[-1]) else "%s → %s" % (cost(first), cost(spells[-1]))),
        cd or "—", db.duration_text(first), db.range_text(first), reag))
P("")
P("Réincarnation : sort passif `20608` (niveau 30), résurrection `21169` avec 20 % de vie et de mana, catégorie de recharge")
P("`1161` de **3600 s** ; le talent Réincarnation améliorée (`16184`, 2 rangs) retire 10 min par rang.")
P("Loup fantôme : `2645` « Only useable outdoors » ; le talent Loup fantôme amélioré (`16262`) le remplace par `1238640`,")
P("utilisable en intérieur.")
P("")

# ---------------------------------------------------------------- objets
P("## 7. Objets")
P("")
P("| Objet (frFR) | Nom anglais | Objet | Rôle | Pile | Unique | Prix d'achat |")
P("|---|---|---|---|---|---|---|")
for item, role in ((5175, "catégorie de totem 2 (Terre)"), (5176, "catégorie de totem 4 (Feu)"), (5177, "catégorie de totem 5 (Eau)"),
                   (5178, "catégorie de totem 3 (Air)"), (17030, "réactif de Réincarnation"), (17057, "réactif de Respiration aquatique"),
                   (17058, "réactif de Marche sur l'eau")):
    row = db.ITEMSPARSE[item]
    buy = int(row["BuyPrice"])
    price = "—" if not buy else ("%d pa" % (buy // 100) if buy >= 100 else "%d pc" % buy)
    P("| %s | %s | `%d` | %s | %s | %s | %s |" % (ITEM_FR.get(item, "?"), row["Display_lang"], item, role, row["Stackable"],
                                              "oui" if row["MaxCount"] == "1" else "non", price))
P("")
P("Aucun objet de la table `ItemSparse` ne porte la catégorie de totem `367` « Elemental Totem » (masque 15, les quatre")
P("éléments) : dans ce build, seuls les quatre objets de quête ouvrent les totems.")
P("")

# ---------------------------------------------------------------- talents
P("## 8. Arbre de talents du chamane (Forever)")
P("")
P("Les talents de Forever sont dans les tables `Trait*` (arbre `1082`, lié à la ligne de compétence 373) ; la table `Talent`")
P("du build ne contient que l'ancien arbre vanilla. Points requis d'après `TraitCond.SpentAmountRequired`.")
P("")
defs = db.by("TraitDefinition", "ID")
entries = db.by("TraitNodeEntry", "ID")
by_node = {}
for r in db.rows("TraitNodeXTraitNodeEntry"):
    by_node.setdefault(int(r["TraitNodeID"]), []).append(int(r["TraitNodeEntryID"]))
cond_by_id = {int(c["ID"]): c for c in db.rows("TraitCond")}
groups_of_node = {}
for r in db.rows("TraitNodeGroupXTraitNode"):
    groups_of_node.setdefault(int(r["TraitNodeID"]), []).append(int(r["TraitNodeGroupID"]))
conds_of_group = {}
for r in db.rows("TraitNodeGroupXTraitCond"):
    conds_of_group.setdefault(int(r["TraitNodeGroupID"]), []).append(int(r["TraitCondID"]))
branches = {"Élémentaire": [], "Amélioration": [], "Restauration": []}
for n in db.rows("TraitNode"):
    if n["TraitTreeID"] != "1082":
        continue
    x = int(n["PosX"])
    branch = "Élémentaire" if x < 4000 else ("Amélioration" if x < 8000 else "Restauration")
    points = 0
    for g in groups_of_node.get(int(n["ID"]), []):
        for c in conds_of_group.get(g, []):
            cc = cond_by_id.get(c)
            if cc:
                points = max(points, int(cc["SpentAmountRequired"] or 0))
    for e in by_node.get(int(n["ID"]), []):
        en = entries.get(e)
        d = defs.get(int(en["TraitDefinitionID"])) if en else None
        if d:
            s = int(d["SpellID"] or 0)
            branches[branch].append((points, int(n["PosX"]), fr(s), s, en["MaxRanks"]))
n_talents = 0
for branch in ("Élémentaire", "Amélioration", "Restauration"):
    rows = sorted(branches[branch])
    n_talents += len(rows)
    P("**%s** : %s." % (branch, " ; ".join("%s (`%d`, %s rang%s, %d pts)" % (name, s, r, "s" if r != "1" else "", pts) for pts, _, name, s, r in rows)))
    P("")
P("%d talents. Pas de Maîtrise totémique dans cet arbre : le rayon des totems de buff vient des tables (30 m)." % n_talents)
P("")


# ---------------------------------------------------------------- quêtes des totems
import json
QUESTS = sys.argv[4] if len(sys.argv) > 4 else None
if QUESTS:
    rows = [json.loads(line) for line in open(QUESTS, encoding="utf-8")]
    P("## 9. Quêtes des objets-totems (base du dépôt)")
    P("")
    P("Source : `data/forever/quests.jsonl` (quêtes dont `requiredClasses` contient le chamane, masque 64). Camp d'après")
    P("`requiredRaces` : `8589934770` = Horde, `4294967373` = Alliance, `8589934592` = une race propre à Forever.")
    P("")
    P("| Quête | Nom français (base) | Niveau requis | Horde | Alliance | Autre race |")
    P("|---|---|---|---|---|---|")
    for name in ("Call of Earth", "Call of Fire", "Call of Water", "Call of Air"):
        found = [r for r in rows if r.get("name") == name and int(r.get("requiredClasses") or 0) & 64]
        camps = {"8589934770": [], "4294967373": [], "8589934592": []}
        for r in sorted(found, key=lambda r: r["id"]):
            camps.setdefault(str(r.get("requiredRaces")), []).append("`%d`" % r["id"])
        name_fr = next((r["name_fr"] for r in found if r.get("name_fr")), "—")
        level = min(int(r.get("requiredLevel") or 0) for r in found)
        P("| %s | %s | %d | %s | %s | %s |" % (name, name_fr, level, ", ".join(camps["8589934770"]) or "—",
                                              ", ".join(camps["4294967373"]) or "—", ", ".join(camps["8589934592"]) or "—"))
    P("")

with open(OUT, "w", encoding="utf-8", newline="\n") as handle:
    text = "\n".join(L) + "\n"
    text = text.replace("| instant |", "| instantané |").replace("| - |", "| — |")
    handle.write(text)
print("écrit", OUT, len(L), "lignes ;", n_totems, "totems,", len(totem_slot), "sorts de totem,", n_talents, "talents")
