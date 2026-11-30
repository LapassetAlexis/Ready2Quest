"""Liste des sorts du chamane d'après les tables du client Forever.

Usage : python3 -I shaman_list.py <dossier des CSV> <dossier de sortie>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import db  # noqa: E402  (lit sys.argv[1])

OUT = sys.argv[2]
SHAMAN_MASK = 1 << (7 - 1)

lines = []
P = lines.append

# 1. Classes
P("== ChrClasses ==")
for row in db.rows("ChrClasses"):
    P("  %s id=%s fichier=%s classSet=%s" % (row["Name_lang"], row["ID"], row["Filename"], row["SpellClassSet"]))

# 2. Lignes de compétence du chamane
P("")
P("== Lignes de compétence dont le masque de classe contient le chamane (64) ==")
shaman_lines = set()
for row in db.SRCI:
    mask = int(row["ClassMask"])
    if mask & SHAMAN_MASK:
        skill = int(row["SkillID"])
        sl = db.SKILLLINE.get(skill)
        exclusive = mask == SHAMAN_MASK
        P("  ligne %d « %s » catégorie %s masque %d %s niveau min %s dispo %s" % (
            skill, sl["DisplayName_lang"] if sl else "?", sl["CategoryID"] if sl else "?", mask,
            "(chamane seul)" if exclusive else "", row["MinLevel"], row["Availability"]))
        if exclusive:
            shaman_lines.add(skill)

# 3. Capacités
P("")
P("== Capacités (SkillLineAbility) des lignes propres au chamane : %s ==" % sorted(shaman_lines))
abilities = {}
for row in db.SLA:
    if int(row["SkillLine"]) in shaman_lines:
        abilities.setdefault(int(row["Spell"]), []).append(row)
# plus : toute capacité dont le masque de classe est exactement le chamane
for row in db.SLA:
    if int(row["ClassMask"]) == SHAMAN_MASK:
        abilities.setdefault(int(row["Spell"]), []).append(row)

P("  %d sorts" % len(abilities))


def sort_key(spell):
    base, lvl, _ = db.level(spell)
    return (db.NAME.get(spell, "?"), lvl or base, spell)


by_name = {}
for spell in abilities:
    by_name.setdefault(db.NAME.get(spell, "?"), []).append(spell)

for name in sorted(by_name):
    spells = sorted(by_name[name], key=sort_key)
    P("")
    P("### %s" % name)
    for spell in spells:
        sla = abilities[spell][0]
        base, lvl, top = db.level(spell)
        line_id = int(sla["SkillLine"])
        P("  [%d] %s | niveau %d (base %d, max %d) | ligne %d « %s » | acquisition %s | remplace %s | %s | incant. %s | %s | durée %s | portée %s | école %s | icône %d" % (
            spell, db.sub(spell) or "-", lvl, base, top, line_id,
            db.SKILLLINE[line_id]["DisplayName_lang"] if line_id in db.SKILLLINE else "?",
            sla["AcquireMethod"], sla["SupercedesSpell"], db.cost_text(spell), db.cast_text(spell),
            db.cooldown_text(spell), db.duration_text(spell), db.range_text(spell), db.school(spell), db.icon(spell)))
        extra = []
        r = db.reagents_text(spell)
        if r:
            extra.append("réactifs : " + r)
        t = db.totems_text(spell)
        if t:
            extra.append("exige : " + t)
        if spell in db.SHAPESHIFT:
            s = db.SHAPESHIFT[spell]
            extra.append("formes : masque %s exclu %s" % (s["ShapeshiftMask_0"], s["ShapeshiftExclude_0"]))
        if spell in db.EQUIPPED:
            e = db.EQUIPPED[spell]
            extra.append("équipement : classe %s sous-classes %s types %s" % (e["EquippedItemClass"], e["EquippedItemSubclass"], e["EquippedItemInvTypes"]))
        ao = db.first(db.AURAOPT, spell)
        if ao and (int(ao["ProcCharges"]) or int(ao["ProcChance"]) not in (0, 101) or int(ao["CumulativeAura"])):
            extra.append("aura : charges %s, chance %s, cumul %s" % (ao["ProcCharges"], ao["ProcChance"], ao["CumulativeAura"]))
        cat = db.first(db.CATEGORIES, spell)
        if cat and (int(cat["DispelType"]) or int(cat["Mechanic"]) or int(cat["PreventionType"])):
            extra.append("dissipation %s mécanique %s prévention %s" % (cat["DispelType"], cat["Mechanic"], cat["PreventionType"]))
        a = db.attrs(spell)
        if a:
            extra.append("attr %s" % ",".join("%x" % (v & 0xFFFFFFFF) for v in a[:8]))
        if extra:
            P("      " + " ; ".join(extra))
        eff = db.effects_text(spell)
        if eff:
            P(eff)
    # description du plus haut rang
    last = spells[-1]
    d = db.describe(last)
    if d:
        P("      description [%d] : %s" % (last, d))
    ad = db.aura_describe(last)
    if ad:
        P("      aura [%d] : %s" % (last, ad))

with open(os.path.join(OUT, "shaman_abilities.txt"), "w", encoding="utf-8") as handle:
    handle.write("\n".join(lines) + "\n")
print("écrit", len(lines), "lignes ;", len(abilities), "sorts ;", len(by_name), "noms")
