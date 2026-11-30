"""Données de la maquette de la roue des totems : totems appris, élément, niveau, icône.

Usage : python3 -I wheel_data.py <CSV enUS> <CSV localisés> <dossier des icônes> <sortie json>
Les icônes (.blp du client, lues comme données) sont converties en PNG 48 px.
"""
import base64
import csv
import io
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import db  # noqa: E402

LOC, ICONS, OUT = sys.argv[2], sys.argv[3], sys.argv[4]
with open(os.path.join(LOC, "SpellName_frFR.csv"), encoding="utf-8", newline="") as handle:
    FR = {int(r["ID"]): r["Name_lang"] for r in csv.DictReader(handle)}

learned = {}
for row in db.SLA:
    if int(row["SkillLine"]) in (373, 374, 375) and row["AcquireMethod"] != "3":
        learned[int(row["Spell"])] = row


def lvl(spell):
    base, spell_level, _ = db.level(spell)
    return spell_level or base


SLOT_KEY = {1: "fire", 2: "earth", 3: "water", 4: "air"}
by_name = {}
for spell in learned:
    for e in db.EFFECTS.get(spell, []):
        if int(e["Effect"]) == 28:
            sp = db.SUMMONPROP.get(int(e["EffectMiscValue_1"]))
            if sp and int(sp["Slot"]) in SLOT_KEY and int(sp["Title"]) == 4:
                by_name.setdefault(db.NAME[spell], {"slot": int(sp["Slot"]), "spells": []})["spells"].append(spell)

# effet court, écrit pour la maquette (le jeu fournira la description en jeu)
EFFECT = {
    "Stoneskin Totem": "réduit les dégâts physiques subis", "Earthbind Totem": "ralentit les ennemis proches",
    "Stoneclaw Totem": "attire les ennemis sur lui", "Strength of Earth Totem": "augmente la Force",
    "Tremor Totem": "retire peur, charme et sommeil", "Searing Totem": "attaque un ennemi proche",
    "Frost Resistance Totem": "résistance au Givre", "Magma Totem": "dégâts de Feu autour de lui",
    "Flametongue Totem": "dégâts de Feu sur les coups", "Mana Tide Totem": "rend beaucoup de mana au groupe",
    "Healing Stream Totem": "soigne le groupe peu à peu", "Poison Cleansing Totem": "retire les poisons",
    "Mana Spring Totem": "rend du mana au groupe", "Fire Resistance Totem": "résistance au Feu",
    "Disease Cleansing Totem": "retire les maladies", "Nature Resistance Totem": "résistance à la Nature",
    "Grounding Totem": "absorbe un sort ennemi", "Windfury Totem": "attaques supplémentaires",
    "Sentry Totem": "surveille un endroit", "Windwall Totem": "réduit les dégâts à distance",
    "Grace of Air Totem": "augmente l'Agilité",
}


def icon_png(fdid):
    path = os.path.join(ICONS, "%d.blp" % fdid)
    if not os.path.exists(path) or os.path.getsize(path) < 100:
        subprocess.run(["curl", "-s", "-L", "-m", "60", "-A", "db2-csv-reader", "-o", path,
                        "https://wago.tools/api/casc/%d" % fdid], check=False)
    from PIL import Image
    image = Image.open(path).convert("RGBA")
    # sans le liseré gris des icônes de sort
    w, h = image.size
    crop = int(w * 0.07)
    image = image.crop((crop, crop, w - crop, h - crop)).resize((48, 48), Image.LANCZOS)
    buffer = io.BytesIO()
    image.convert("RGB").save(buffer, format="PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(buffer.getvalue()).decode("ascii")


totems = []
for name, info in by_name.items():
    spells = sorted(info["spells"], key=lambda s: (lvl(s), s))
    first = spells[0]
    level = lvl(first)
    talent = level <= 1
    fdid = db.icon(first)
    totems.append({
        "id": first, "en": name, "fr": FR.get(first, name), "element": SLOT_KEY[info["slot"]],
        "level": 40 if talent else level, "talent": talent, "effect": EFFECT.get(name, ""),
        "duration": db.duration_text(spells[-1]), "icon": icon_png(fdid), "fdid": fdid,
    })
order = {"earth": 0, "fire": 1, "water": 2, "air": 3}
totems.sort(key=lambda t: (order[t["element"]], t["level"], t["id"]))
extras = []
for spell, key in ((36936, "recall"),):
    extras.append({"id": spell, "key": key, "fr": FR.get(spell), "en": db.NAME[spell], "level": lvl(spell),
                   "icon": icon_png(db.icon(spell)), "fdid": db.icon(spell)})
with open(OUT, "w", encoding="utf-8") as handle:
    json.dump({"totems": totems, "extras": extras}, handle, ensure_ascii=False)
print(len(totems), "totems,", len(extras), "outils ; taille", os.path.getsize(OUT), "octets")
for t in totems:
    print(" ", t["element"].ljust(6), str(t["level"]).rjust(2), t["fr"], "| icône", t["fdid"])
