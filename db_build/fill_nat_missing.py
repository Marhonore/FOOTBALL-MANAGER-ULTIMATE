# -*- coding: utf-8 -*-
"""Recherche ciblée Wikidata (API wbsearchentities + wbgetentities) pour les joueurs
restés sans nationalité après le passage SPARQL par libellé exact.
Écrit db_build/scraped/nat_overrides.json : {norm(name): {"nat": <nom anglais du pays>,
"qid": ..., "dob": ...}} — la conversion en français est faite par NAT_EN2FR dans build_db.py.
Règle de sécurité : on ne retient un candidat que si sa date de naissance (P569) est
compatible avec celle déjà connue en base (même année, ou ±1 si la base estime l'année)."""
import json, time, urllib.request, urllib.parse, unicodedata, os

HERE = os.path.dirname(os.path.abspath(__file__))
UA = {"User-Agent": "FMU-DB-builder/1.0 (jeu Godot; contact: marhonore)"}
CONSULTED = "2026-12-06"

def norm(s):
    return "".join(c for c in unicodedata.normalize("NFD", s.lower())
                   if unicodedata.category(c) != "Mn" and c.isalnum())

def api(params):
    url = "https://www.wikidata.org/w/api.php?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers=UA)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except Exception as e:
            print("   retry", attempt + 1, e)
            time.sleep(2.0)
    return None

def claims_of(qid):
    d = api({"action": "wbgetentities", "ids": qid, "props": "claims", "format": "json"})
    return (d or {}).get("entities", {}).get(qid, {}).get("claims", {})

def first_time(claims, prop):
    for c in claims.get(prop, []):
        dv = c.get("mainsnak", {}).get("datavalue", {}).get("value", {})
        t = dv.get("time", "")
        if t.startswith("-") is False and len(t) > 10:
            return t[1:11]  # +-prefixed ISO
    return None

def country_of(claims):
    for c in claims.get("P27", []):
        dv = c.get("mainsnak", {}).get("datavalue", {}).get("value", {})
        qid = dv.get("id")
        if qid:
            d = api({"action": "wbgetentities", "ids": qid, "props": "labels",
                     "languages": "en", "format": "json"})
            lbl = (((d or {}).get("entities", {}).get(qid, {}).get("labels", {}) or {})
                   .get("en", {}).get("value"))
            if lbl:
                return qid, lbl
    return None, None

def year_of(iso):
    try:
        return int(iso[:4])
    except Exception:
        return None

TARGETS = [
    ("Hee-chan Hwang", "1996-01-26", "VERIFIED"),
    ("Junior Dina Ebimbe", "2000-11-21", "VERIFIED"),
    ("Moussa Sylla", "1999-07-01", "ESTIMATED"),
    ("Aidan Borland", "2007-04-25", "VERIFIED"),
    ("Modou Kéba Cissé", "2005-08-04", "VERIFIED"),
    ("Rory Wilson", "2006-01-05", "VERIFIED"),
    ("Kaye Furo", "2007-02-06", "VERIFIED"),
    ("Aarón Anselmino", "2005-04-29", "VERIFIED"),
    ("Emmanuel Emegha", "2003-02-03", "VERIFIED"),
    ("Mohamed Belloumi", "2002-06-01", "VERIFIED"),
    ("Abdul Fatawu", "2004-03-08", "VERIFIED"),
    ("Issa Diop", "1997-01-09", "VERIFIED"),
    ("Julio Enciso", "2004-01-23", "VERIFIED"),
    ("Miodrag Pivaš", "2005-05-17", "VERIFIED"),
    ("Sven Botman", "2000-01-12", "VERIFIED"),
    ("Vakhtang Salia", "2007-08-30", "VERIFIED"),
    ("Kōta Takai", "2004-09-04", "VERIFIED"),
    ("Yang Min-hyeok", "2006-04-16", "VERIFIED"),
    ("Raphinha", "1997-07-01", "ESTIMATED"),
    ("Bambo Diaby", "1997-12-17", "VERIFIED"),
    ("Valeri Vladimirov", "2008-06-04", "VERIFIED"),
    ("Jay Enem", "2003-03-11", "VERIFIED"),
    ("Jayden Addai", "2005-08-26", "VERIFIED"),
    ("Kaiki Bruno", "2003-03-08", "VERIFIED"),
    ("Adrian Przyborek", "2007-01-01", "VERIFIED"),
    ("Wesley", "2003-09-06", "VERIFIED"),
]

out = {}
# fusion : on conserve les entrées déjà trouvées lors des exécutions précédentes
_OV_P = os.path.join(HERE, "scraped", "nat_overrides.json")
if os.path.exists(_OV_P):
    out.update(json.load(open(_OV_P, encoding="utf-8")))
for name, known_dob, dstat in TARGETS:
    if norm(name) in out:
        print("==", name, "(déjà résolu)")
        continue
    ky = year_of(known_dob)
    print("==", name)
    s = api({"action": "wbsearchentities", "search": name, "language": "en",
             "type": "item", "limit": 6, "format": "json"})
    cands = [r["id"] for r in (s or {}).get("search", [])]
    if not cands:
        # repli : QID depuis la page Wikipedia anglaise (pageprops -> wikibase_item)
        w = api({"action": "query", "titles": name, "prop": "pageprops",
                 "format": "json", "redirects": 1})
        for pg in ((w or {}).get("query", {}).get("pages", {}) or {}).values():
            q = (pg.get("pageprops", {}) or {}).get("wikibase_item")
            if q:
                cands = [q]
                break
    picked = None
    for qid in cands:
        cl = claims_of(qid)
        is_human = any(c.get("mainsnak", {}).get("datavalue", {}).get("value", {}).get("id") == "Q5"
                       for c in cl.get("P31", []))
        is_foot = any(c.get("mainsnak", {}).get("datavalue", {}).get("value", {}).get("id") == "Q937857"
                      for c in cl.get("P106", []))
        if not (is_human and is_foot):
            continue
        dob = first_time(cl, "P569")
        cy = year_of(dob or "")
        ok = False
        if dob and cy is not None:
            ok = (cy == ky) if dstat == "VERIFIED" else abs(cy - ky) <= 1
        if not ok:
            continue
        cqid, clabel = country_of(cl)
        if clabel:
            clabel = {"Kingdom of the Netherlands": "Netherlands"}.get(clabel, clabel)
            picked = {"nat": clabel, "qid": qid, "dob": dob}
            print("   OK", qid, clabel, dob)
            break
        time.sleep(1.2)
    if not picked:
        print("   !! introuvable / non confirmé")
    else:
        out[norm(name)] = picked
    time.sleep(1.5)

with open(os.path.join(HERE, "scraped", "nat_overrides.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=1, sort_keys=True)
print("écrites :", len(out), "/", len(TARGETS))
