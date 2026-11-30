#!/usr/bin/env python3
"""Assemble la maquette jouable de la roue des totems (disposition B).

    python3 -I roue_construire.py <roue_modele.html> <donnees.json> <sortie.html>

`donnees.json` vient de `wheel_data.py` : il contient les icônes du jeu (en
base64). Le fichier produit aussi : il reste hors du dépôt, on ne le publie pas.

Contrôle sans écran, avec un navigateur sans fenêtre :
    <navigateur> --headless=new --dump-dom "file://<sortie.html>#selftest"
      -> le bloc <pre id="selftest"> donne, par niveau, le nombre de parts et
         d'angles sans totem ; <pre id="err"> doit rester vide.
    <navigateur> --headless=new --screenshot=vue.png "file://<sortie.html>#shot=B,40,60,-20"
      -> roue ouverte au niveau 40, curseur décalé de (60, -20).
"""
import json
import sys


def main(template_path, data_path, out_path):
    with open(template_path, encoding="utf-8") as handle:
        template = handle.read()
    with open(data_path, encoding="utf-8") as handle:
        data = json.load(handle)
    for entry in data["totems"] + data["extras"]:
        entry.pop("fdid", None)
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    if template.count("/*DATA*/") != 1:
        raise SystemExit("le modèle doit contenir une seule fois /*DATA*/")
    with open(out_path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(template.replace("/*DATA*/", payload))
    print("%s : %d octets" % (out_path, len(template) + len(payload)))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
