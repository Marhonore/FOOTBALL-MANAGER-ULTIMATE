# Complète nationalité / date de naissance / taille / pied depuis Wikidata (CC0).
# Sortie : db_build/scraped/wikidata_players.json  {nom_normalise: {nat, dob, height, foot, qid}}
import json, os, re, time, urllib.request, urllib.parse, unicodedata

BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, "scraped", "wikidata_players.json")
DB = os.path.join(BASE, "..", "FOOTBALL_MANAGER_ULTIMATE_DATABASE")
CONSULTED = "2026-12-06"
UA = {"User-Agent": "FMU-database-research/1.0 (contact: local script)"}

# 1) joueurs à compléter (nat OU dob OU taille manquantes) — FUSION avec les données existantes
players = {}
if os.path.exists(OUT):
    players = json.load(open(OUT, encoding="utf-8"))
pd = os.path.join(DB, "players")
_added = 0
for fn in os.listdir(pd):
    p = json.load(open(os.path.join(pd, fn)))
    need = (p["nationality"]["status"] == "UNKNOWN" or p["dob"]["status"] == "UNKNOWN"
            or p["height_cm"]["status"] == "UNKNOWN")
    if need and p["full_name"] not in players:
        players[p["full_name"]] = {"club": p["club"]["current"], "nat": None, "dob": None,
                                   "height": None, "foot": None, "qid": None,
                                   "known_dob": p["dob"].get("value")}
        _added += 1
print("joueurs existants : %d | ajoutés depuis la base : %d" % (len(players) - _added, _added))

NAMES = sorted(players)
BATCH = 80
Q = """
SELECT ?lbl ?item ?cit ?dob ?h ?foot WHERE {
  VALUES ?lbl { %s }
  ?item rdfs:label|skos:altLabel ?lbl ; wdt:P31 wd:Q5 ; wdt:P106 wd:Q937857 .
  OPTIONAL { ?item wdt:P27 ?c . ?c rdfs:label ?cit . FILTER(LANG(?cit)="en") }
  OPTIONAL { ?item wdt:P569 ?dob }
  OPTIONAL { ?item wdt:P2048 ?hv . ?hv wikibase:quantityAmount ?h }
  OPTIONAL { ?item wdt:P423 ?fv . ?fv rdfs:label ?foot . FILTER(LANG(?foot)="en") }
}"""

def qslug(n):
    return '"%s"@en' % n.replace('"', "")

out = {}
for i in range(0, len(NAMES), BATCH):
    batch = NAMES[i:i + BATCH]
    query = Q % " ".join(qslug(n) for n in batch)
    url = "https://query.wikidata.org/sparql?query=%s&format=json" % urllib.parse.quote(query)
    ok = False
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers=UA)
            d = json.loads(urllib.request.urlopen(req, timeout=120).read().decode("utf-8"))
            ok = True
            break
        except Exception as e:
            print("  batch %d tentative %d echec: %s" % (i, attempt, str(e)[:100]))
            time.sleep(4)
    if not ok:
        continue
    seen = {}
    for b in d["results"]["bindings"]:
        lbl = b["lbl"]["value"]
        item = b["item"]["value"].rsplit("/", 1)[-1]
        key = lbl.lower()
        rec = seen.setdefault(key, {"cits": set(), "dobs": set(), "hs": set(), "foot": None, "qids": set()})
        if "cit" in b: rec["cits"].add(b["cit"]["value"])
        if "dob" in b: rec["dobs"].add(b["dob"]["value"][:10])
        if "h" in b:
            try: rec["hs"].add(int(float(b["h"]["value"])))
            except Exception: pass
        if "foot" in b and rec["foot"] is None: rec["foot"] = b["foot"]["value"]
        rec["qids"].add(item)
    for n in batch:
        rec = seen.get(n.lower())
        if not rec: continue
        tgt = players[n]
        # choix : entité avec dob ; si plusieurs, garder celle dont dob == dob connue si dispo
        cands = rec
        if rec["dobs"] and tgt["known_dob"] and tgt["known_dob"] not in rec["dobs"] and len(rec["qids"]) > 1:
            continue  # collision probable : date connue ≠ Wikidata -> on ne prend pas le risque
        if rec["cits"]: tgt["nat"] = sorted(rec["cits"])[0]
        if rec["dobs"]: tgt["dob"] = sorted(rec["dobs"])[0]
        if rec["hs"]: tgt["height"] = sorted(rec["hs"])[0]
        if rec["foot"]: tgt["foot"] = rec["foot"]
        tgt["qid"] = ",".join(sorted(rec["qids"]))
    out.update({k.lower(): v for k, v in ((n, players[n]) for n in batch)})
    print("batch %d-%d : %d entités trouvées" % (i, i + len(batch), len(seen)))
    time.sleep(1.0)

# réécrit par nom d'origine
final = {n: players[n] for n in NAMES}
json.dump(final, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
got_nat = sum(1 for v in final.values() if v["nat"])
got_dob = sum(1 for v in final.values() if v["dob"])
got_h = sum(1 for v in final.values() if v["height"])
got_f = sum(1 for v in final.values() if v["foot"])
print("Wikidata -> nationalité:", got_nat, "| dob:", got_dob, "| taille:", got_h, "| pied:", got_f)
print("sauvé dans", OUT)
