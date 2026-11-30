"""Lecture des tables du client (CSV wago.tools, build 1.60.1.70753).

Les CSV sont des données non fiables : lues comme du texte, jamais exécutées.
Usage : python3 -I db.py  (importé par les autres scripts via runpy/exec).
"""
import csv
import os
import re
import sys

csv.field_size_limit(10 ** 9)
DB = sys.argv[1] if len(sys.argv) > 1 else "."


def rows(table):
    with open(os.path.join(DB, table + ".csv"), encoding="utf-8", newline="") as handle:
        return list(csv.DictReader(handle))


def by(table, key, multi=False):
    out = {}
    for row in rows(table):
        k = int(row[key])
        if multi:
            out.setdefault(k, []).append(row)
        else:
            out.setdefault(k, row)
    return out


NAME = {int(r["ID"]): r["Name_lang"] for r in rows("SpellName")}
SPELL = by("Spell", "ID")
LEVELS = by("SpellLevels", "SpellID", multi=True)
COOLDOWNS = by("SpellCooldowns", "SpellID", multi=True)
MISC = by("SpellMisc", "SpellID", multi=True)
DURATION = by("SpellDuration", "ID")
RANGE = by("SpellRange", "ID")
POWER = by("SpellPower", "SpellID", multi=True)
REAGENTS = by("SpellReagents", "SpellID")
TOTEMS = by("SpellTotems", "SpellID")
AURAOPT = by("SpellAuraOptions", "SpellID", multi=True)
CASTTIMES = by("SpellCastTimes", "ID")
CATEGORIES = by("SpellCategories", "SpellID", multi=True)
RADIUS = by("SpellRadius", "ID")
SHAPESHIFT = by("SpellShapeshift", "SpellID")
EQUIPPED = by("SpellEquippedItems", "SpellID")
ENCHANT = by("SpellItemEnchantment", "ID")
TOTEMCAT = by("TotemCategory", "ID")
SUMMONPROP = by("SummonProperties", "ID")
CATEGORY = by("SpellCategory", "ID")
INTERRUPTS = by("SpellInterrupts", "SpellID", multi=True)
CLASSOPT = by("SpellClassOptions", "SpellID")
EFFECTS = by("SpellEffect", "SpellID", multi=True)
SLA = rows("SkillLineAbility")
SKILLLINE = by("SkillLine", "ID")
SRCI = rows("SkillRaceClassInfo")
TALENT = rows("Talent")
TALENTTAB = by("TalentTab", "ID")
ITEMSPARSE = by("ItemSparse", "ID")
ITEM = by("Item", "ID")
ITEMEFFECT = by("ItemEffect", "SpellID", multi=True)
LEARN = rows("SpellLearnSpell")
LABEL = by("SpellLabel", "SpellID", multi=True)
TARGETRESTR = by("SpellTargetRestrictions", "SpellID", multi=True)

for table in EFFECTS.values():
    table.sort(key=lambda r: (int(r["DifficultyID"]), int(r["EffectIndex"])))


def first(table, spell):
    lst = table.get(spell)
    if not lst:
        return None
    lst = sorted(lst, key=lambda r: int(r.get("DifficultyID", 0) or 0))
    return lst[0]


def fnum(text):
    try:
        value = float(text)
    except (TypeError, ValueError):
        return 0.0
    return value


def nice(value):
    value = fnum(value)
    if abs(value - round(value)) < 1e-6:
        return str(int(round(value)))
    return ("%.3f" % value).rstrip("0").rstrip(".")


def sub(spell):
    row = SPELL.get(spell)
    return row["NameSubtext_lang"] if row else ""


def level(spell):
    row = first(LEVELS, spell)
    if not row:
        return (0, 0, 0)
    return (int(row["BaseLevel"]), int(row["SpellLevel"]), int(row["MaxLevel"]))


def misc(spell):
    return first(MISC, spell)


def duration_ms(spell):
    row = misc(spell)
    if not row:
        return None
    d = DURATION.get(int(row["DurationIndex"] or 0))
    if not d:
        return None
    return (int(d["Duration"]), int(d["MaxDuration"]), int(d["DurationPerLevel"]))


def duration_text(spell):
    d = duration_ms(spell)
    if not d:
        return "-"
    base, top, per = d
    if base < 0:
        return "infini"
    def fmt(ms):
        s = ms / 1000.0
        if s >= 60 and abs(s / 60 - round(s / 60)) < 1e-6:
            return "%d min" % round(s / 60)
        return nice(s) + " s"
    if top and top != base:
        return "%s→%s" % (fmt(base), fmt(top))
    return fmt(base)


def range_text(spell):
    row = misc(spell)
    if not row:
        return "-"
    r = RANGE.get(int(row["RangeIndex"] or 0))
    if not r:
        return "-"
    lo, hi = fnum(r["RangeMin_0"]), fnum(r["RangeMax_0"])
    if hi == 0:
        return "soi"
    if hi >= 50000:
        return "illimitée"
    return ("%s-%s m" % (nice(lo), nice(hi))) if lo else ("%s m" % nice(hi))


def cast_text(spell):
    row = misc(spell)
    if not row:
        return "-"
    c = CASTTIMES.get(int(row["CastingTimeIndex"] or 0))
    if not c:
        return "-"
    base = int(c["Base"])
    return "instant" if base <= 0 else nice(base / 1000.0) + " s"


def cost_text(spell):
    lst = POWER.get(spell)
    if not lst:
        return "-"
    parts = []
    for row in sorted(lst, key=lambda r: int(r["OrderIndex"])):
        mana, pct, ptype = int(row["ManaCost"]), fnum(row["PowerCostPct"]), int(row["PowerType"])
        label = {0: "mana", 1: "rage", 3: "énergie"}.get(ptype, "type%d" % ptype)
        if mana:
            parts.append("%d %s" % (mana, label))
        if pct:
            parts.append("%s%% %s de base" % (nice(pct), label))
    return " + ".join(parts) or "0"


def cooldown_text(spell):
    row = first(COOLDOWNS, spell)
    cat = first(CATEGORIES, spell)
    parts = []
    if row:
        rec, catrec, gcd = int(row["RecoveryTime"]), int(row["CategoryRecoveryTime"]), int(row["StartRecoveryTime"])
        if rec:
            parts.append("recharge %s s" % nice(rec / 1000.0))
        if catrec:
            parts.append("recharge de catégorie %s s" % nice(catrec / 1000.0))
        if gcd:
            parts.append("GCD %s s" % nice(gcd / 1000.0))
    if cat:
        c, src = int(cat["Category"]), int(cat["StartRecoveryCategory"])
        if c:
            crow = CATEGORY.get(c)
            parts.append("cat %d%s" % (c, (" « %s »" % crow["Name_lang"]) if crow and crow["Name_lang"] else ""))
        if src and src != 133:
            parts.append("catGCD %d" % src)
    return ", ".join(parts) or "-"


def reagents_text(spell):
    row = REAGENTS.get(spell)
    if not row:
        return ""
    parts = []
    for i in range(8):
        item, count = int(row["Reagent_%d" % i]), int(row["ReagentCount_%d" % i])
        if item:
            parts.append("%d× %s [objet %d]" % (count, item_name(item), item))
    return ", ".join(parts)


def totems_text(spell):
    row = TOTEMS.get(spell)
    if not row:
        return ""
    parts = []
    for i in range(2):
        cat = int(row["RequiredTotemCategoryID_%d" % i])
        item = int(row["Totem_%d" % i])
        if cat:
            c = TOTEMCAT.get(cat)
            parts.append("catégorie de totem %d « %s »" % (cat, c["Name_lang"] if c else "?"))
        if item:
            parts.append("objet %d « %s »" % (item, item_name(item)))
    return ", ".join(parts)


def item_name(item):
    row = ITEMSPARSE.get(item)
    return row["Display_lang"] if row else "?"


def attrs(spell):
    row = misc(spell)
    if not row:
        return []
    return [int(row["Attributes_%d" % i]) for i in range(17)]


def school(spell):
    row = misc(spell)
    if not row:
        return "-"
    mask = int(row["SchoolMask"])
    names = [(1, "Physique"), (2, "Sacré"), (4, "Feu"), (8, "Nature"), (16, "Givre"), (32, "Ombre"), (64, "Arcanes")]
    return "+".join(n for bit, n in names if mask & bit) or "-"


def icon(spell):
    row = misc(spell)
    return int(row["SpellIconFileDataID"]) if row else 0


EFFECT_NAMES = {
    0: "NONE", 2: "SCHOOL_DAMAGE", 3: "DUMMY", 5: "TELEPORT_UNITS", 6: "APPLY_AURA", 8: "POWER_DRAIN", 10: "HEAL",
    16: "QUEST_COMPLETE", 17: "WEAPON_DAMAGE_NOSCHOOL", 18: "RESURRECT", 24: "CREATE_ITEM", 27: "PERSISTENT_AREA_AURA",
    28: "SUMMON", 29: "LEAP", 30: "ENERGIZE", 31: "WEAPON_PERCENT_DAMAGE", 35: "APPLY_AREA_AURA_PARTY",
    36: "LEARN_SPELL", 38: "DISPEL", 41: "JUMP", 42: "JUMP_DEST", 44: "SKILL_STEP", 53: "ENCHANT_ITEM",
    54: "ENCHANT_ITEM_TEMPORARY", 58: "WEAPON_DAMAGE", 64: "TRIGGER_SPELL", 65: "APPLY_AREA_AURA_RAID",
    67: "HEAL_MAX_HEALTH", 68: "INTERRUPT_CAST", 74: "SUMMON_TOTEM", 77: "SCRIPT_EFFECT", 80: "ADD_COMBO_POINTS",
    87: "SUMMON_TOTEM_SLOT1", 88: "SUMMON_TOTEM_SLOT2", 89: "SUMMON_TOTEM_SLOT3", 90: "SUMMON_TOTEM_SLOT4",
    94: "SELF_RESURRECT", 96: "CHARGE", 98: "KNOCK_BACK", 99: "DISENCHANT", 108: "DISPEL_MECHANIC",
    113: "RESURRECT_NEW", 119: "APPLY_AREA_AURA_PET", 121: "NORMALIZED_WEAPON_DMG", 126: "STEAL_BENEFICIAL_BUFF",
    128: "APPLY_AREA_AURA_FRIEND", 129: "APPLY_AREA_AURA_ENEMY", 136: "HEAL_PCT", 137: "ENERGIZE_PCT",
    143: "APPLY_AREA_AURA_OWNER", 151: "TRIGGER_SPELL_2", 164: "REMOVE_AURA", 202: "APPLY_AURA_2",
}
AURA_NAMES = {
    0: "", 3: "PERIODIC_DAMAGE", 4: "DUMMY", 5: "MOD_CONFUSE", 7: "MOD_FEAR", 8: "PERIODIC_HEAL",
    10: "MOD_THREAT", 12: "MOD_STUN", 13: "MOD_DAMAGE_DONE", 14: "MOD_DAMAGE_TAKEN", 15: "DAMAGE_SHIELD",
    16: "MOD_STEALTH", 18: "MOD_INVISIBILITY", 20: "OBS_MOD_HEALTH", 21: "OBS_MOD_POWER", 22: "MOD_RESISTANCE",
    23: "PERIODIC_TRIGGER_SPELL", 24: "PERIODIC_ENERGIZE", 26: "MOD_ROOT", 27: "MOD_SILENCE", 29: "MOD_STAT",
    30: "MOD_SKILL", 31: "MOD_INCREASE_SPEED", 33: "MOD_DECREASE_SPEED", 34: "MOD_INCREASE_HEALTH",
    35: "MOD_INCREASE_ENERGY", 36: "MOD_SHAPESHIFT", 39: "SCHOOL_IMMUNITY", 40: "DAMAGE_IMMUNITY",
    41: "DISPEL_IMMUNITY", 42: "PROC_TRIGGER_SPELL", 43: "PROC_TRIGGER_DAMAGE", 44: "TRACK_CREATURES",
    47: "MOD_PARRY_PERCENT", 49: "MOD_DODGE_PERCENT", 52: "MOD_WEAPON_CRIT_PERCENT", 53: "PERIODIC_LEECH",
    54: "MOD_HIT_CHANCE", 55: "MOD_SPELL_HIT_CHANCE", 56: "TRANSFORM", 57: "MOD_SPELL_CRIT_CHANCE",
    60: "MOD_PACIFY_SILENCE", 61: "MOD_SCALE", 64: "PERIODIC_MANA_LEECH", 65: "MOD_CASTING_SPEED_NOT_STACK",
    69: "SCHOOL_ABSORB", 71: "MOD_SPELL_CRIT_CHANCE_SCHOOL", 72: "MOD_POWER_COST_SCHOOL_PCT",
    73: "MOD_POWER_COST_SCHOOL", 74: "REFLECT_SPELLS_SCHOOL", 77: "MECHANIC_IMMUNITY", 78: "MOUNTED",
    79: "MOD_DAMAGE_PERCENT_DONE", 80: "MOD_PERCENT_STAT", 82: "WATER_BREATHING", 84: "MOD_REGEN",
    85: "MOD_POWER_REGEN", 87: "MOD_DAMAGE_PERCENT_TAKEN", 89: "PERIODIC_DAMAGE_PERCENT", 97: "MANA_SHIELD",
    99: "MOD_ATTACK_POWER", 101: "MOD_RESISTANCE_PCT", 103: "MOD_TOTAL_THREAT", 104: "WATER_WALK",
    105: "FEATHER_FALL", 106: "HOVER", 107: "ADD_FLAT_MODIFIER", 108: "ADD_PCT_MODIFIER", 109: "ADD_TARGET_TRIGGER",
    110: "MOD_POWER_REGEN_PERCENT", 112: "OVERRIDE_CLASS_SCRIPTS", 115: "MOD_HEALING", 116: "MOD_REGEN_DURING_COMBAT",
    117: "MOD_MECHANIC_RESISTANCE", 118: "MOD_HEALING_PCT", 123: "MOD_TARGET_RESISTANCE", 124: "MOD_RANGED_ATTACK_POWER",
    129: "MOD_SPEED_ALWAYS", 132: "MOD_INCREASE_ENERGY_PERCENT", 133: "MOD_INCREASE_HEALTH_PERCENT",
    134: "MOD_MANA_REGEN_INTERRUPT", 135: "MOD_HEALING_DONE", 136: "MOD_HEALING_DONE_PERCENT",
    137: "MOD_TOTAL_STAT_PERCENTAGE", 138: "MOD_MELEE_HASTE", 142: "MOD_BASE_RESISTANCE_PCT",
    143: "MOD_RESISTANCE_EXCLUSIVE", 144: "SAFE_FALL", 153: "SPLIT_DAMAGE_FLAT", 157: "MOD_PET_DAMAGE",
    166: "MOD_ATTACK_POWER_PCT", 174: "MOD_SPELL_DAMAGE_OF_STAT_PERCENT", 189: "MOD_RATING",
    226: "PERIODIC_DUMMY", 232: "MECHANIC_DURATION_MOD",
}


def effects_text(spell, indent="      "):
    out = []
    for e in EFFECTS.get(spell, []):
        eff, aura = int(e["Effect"]), int(e["EffectAura"])
        if eff == 0 and aura == 0:
            continue
        parts = ["#%s %s(%d)" % (e["EffectIndex"], EFFECT_NAMES.get(eff, "EFFECT"), eff)]
        if aura:
            parts.append("aura %s(%d)" % (AURA_NAMES.get(aura, "AURA"), aura))
        bp = fnum(e["EffectBasePointsF"])
        if bp:
            parts.append("valeur %s" % nice(bp))
        rpl = fnum(e["EffectRealPointsPerLevel"])
        if rpl:
            parts.append("+%s/niv" % nice(rpl))
        var = fnum(e["Variance"])
        if var:
            parts.append("variance %s" % nice(var))
        coef = fnum(e["EffectBonusCoefficient"])
        if coef:
            parts.append("coef %s" % nice(coef))
        apc = fnum(e["BonusCoefficientFromAP"])
        if apc:
            parts.append("coefPA %s" % nice(apc))
        per = int(e["EffectAuraPeriod"] or 0)
        if per:
            parts.append("période %s s" % nice(per / 1000.0))
        m0, m1 = int(e["EffectMiscValue_0"]), int(e["EffectMiscValue_1"])
        if m0 or m1:
            parts.append("misc %d/%d" % (m0, m1))
            if eff == 28 and m1 in SUMMONPROP:
                sp = SUMMONPROP[m1]
                parts.append("[invocation : control %s, title %s, slot %s]" % (sp["Control"], sp["Title"], sp["Slot"]))
            if eff in (53, 54) and m0 in ENCHANT:
                en = ENCHANT[m0]
                parts.append("[enchantement %d « %s », durée %s s, charges %s]" % (m0, en["Name_lang"], en["Duration"], en["Charges"]))
        trig = int(e["EffectTriggerSpell"])
        if trig:
            parts.append("déclenche %d « %s »" % (trig, NAME.get(trig, "?")))
        for i in range(2):
            r = int(e["EffectRadiusIndex_%d" % i] or 0)
            if r and r in RADIUS:
                parts.append("rayon %s m" % nice(RADIUS[r]["Radius"]))
        t0, t1 = int(e["ImplicitTarget_0"]), int(e["ImplicitTarget_1"])
        parts.append("cible %d/%d" % (t0, t1))
        ct = int(e["EffectChainTargets"] or 0)
        if ct:
            parts.append("chaîne %d" % ct)
        mech = int(e["EffectMechanic"] or 0)
        if mech:
            parts.append("mécanique %d" % mech)
        it = int(e["EffectItemType"] or 0)
        if it:
            parts.append("objet %d « %s »" % (it, item_name(it)))
        out.append(indent + " ".join(parts))
    return "\n".join(out)


def clean(text):
    return re.sub(r"\s+", " ", text or "").strip()


def describe(spell):
    row = SPELL.get(spell)
    if not row:
        return ""
    return clean(row["Description_lang"])


def aura_describe(spell):
    row = SPELL.get(spell)
    if not row:
        return ""
    return clean(row["AuraDescription_lang"])
