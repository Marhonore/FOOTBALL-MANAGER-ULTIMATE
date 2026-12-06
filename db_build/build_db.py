#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Construit FOOTBALL_MANAGER_ULTIMATE_DATABASE — Lot 1 : Angleterre, Premier League 2026-27.
Sources : Wikipedia (pages saison 2026-27, consultées le 2026-12-06)."""
import json, os, re, unicodedata, datetime

OUT = "/workspace/fmu/FOOTBALL_MANAGER_ULTIMATE_DATABASE"
CONSULTED = "2026-12-06"
SEASON = "2026-27"
AS_OF = "2026-12-06"

SRC_PL = "https://en.wikipedia.org/wiki/2026%E2%80%9327_Premier_League"
SRC_ARS = "https://en.wikipedia.org/wiki/2026%E2%80%9327_Arsenal_F.C._season"
SRC_LIV = "https://en.wikipedia.org/wiki/2026%E2%80%9327_Liverpool_F.C._season"
SRC_HUL = "https://en.wikipedia.org/wiki/2026%E2%80%9327_Hull_City_A.F.C._season"

def slug(s):
    s = unicodedata.normalize("NFD", s)
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    s = s.lower().replace("ø", "o").replace("æ", "ae")
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    return s

def age(dob):
    d = datetime.date.fromisoformat(dob)
    ref = datetime.date(2026, 12, 6)
    return ref.year - d.year - ((ref.month, ref.day) < (d.month, d.day))

def V(val):  # verified
    return {"value": val, "status": "VERIFIED", "source": None, "checked": CONSULTED}
def U():    # unknown
    return {"value": None, "status": "UNKNOWN", "source": None, "checked": CONSULTED}
def E(val, conf="low"):  # estimated
    return {"value": val, "status": "ESTIMATED", "confidence": conf, "source": None, "checked": CONSULTED}

# ---------------------------------------------------------------- CLUBS (20, PL 2026-27)
# name, short, city, stadium, capacity, manager, captain, kit, sponsor, colors
CLUBS_RAW = [
    ("Arsenal", "Arsenal", "London (Holloway)", "Emirates Stadium", 60704, "Mikel Arteta", "Martin Ødegaard", "Adidas", "Emirates", "rouge et blanc (tenue domicile 2026-27)"),
    ("Aston Villa", "Villa", "Birmingham", "Villa Park", 36887, "Unai Emery", "John McGinn", "Adidas", "Visit Rwanda", None),
    ("Bournemouth", "Bournemouth", "Bournemouth", "Dean Court", 12357, "Marco Rose", "Adam Smith", "Hummel", "Vitality", None),
    ("Brentford", "Brentford", "London (Brentford)", "Brentford Community Stadium", 17250, "Keith Andrews", "Nathan Collins", "Joma", "Indeed", None),
    ("Brighton & Hove Albion", "Brighton", "Falmer", "Falmer Stadium", 32176, "Fabian Hürzeler", "Lewis Dunk", "Nike", "American Express", None),
    ("Chelsea", "Chelsea", "London (Fulham)", "Stamford Bridge", 40044, "Xabi Alonso", "Reece James", "Nike", "USDC", None),
    ("Coventry City", "Coventry", "Coventry", "Coventry Building Society Arena", 32609, "Frank Lampard", "Matt Grimes", "Hummel", "Monzo", None),
    ("Crystal Palace", "Palace", "London (Selhurst)", "Selhurst Park", 25194, "Thomas Frank", "Dean Henderson", "Macron", "Temporal", None),
    ("Everton", "Everton", "Liverpool (Vauxhall)", "Hill Dickinson Stadium", 52769, "David Moyes", "James Tarkowski", "Castore", "CMC Markets", None),
    ("Fulham", "Fulham", "London (Fulham)", "Craven Cottage", 28107, "Álvaro Arbeloa", "Tom Cairney", "Adidas", "Clickhouse", None),
    ("Hull City", "Hull", "Kingston upon Hull", "MKM Stadium", 24983, "Sergej Jakirović", "Lewie Coyle", "Oxen", "Corendon Airlines", None),
    ("Ipswich Town", "Ipswich", "Ipswich", "Portman Road", 30056, "Gary O'Neil", "Dara O'Shea", "Umbro", "Halo Service Solutions", None),
    ("Leeds United", "Leeds", "Leeds", "Elland Road", 37633, "Daniel Farke", "Ethan Ampadu", "Adidas", "Red Bull", None),
    ("Liverpool", "Liverpool", "Liverpool (Anfield)", "Anfield", 61276, "Andoni Iraola", "Virgil van Dijk", "Adidas", "Standard Chartered", None),
    ("Manchester City", "Man City", "Manchester (Bradford)", "City of Manchester Stadium", 61038, "Enzo Maresca", "Rúben Dias", "Puma", "Etihad Airways", None),
    ("Manchester United", "Man United", "Manchester (Trafford)", "Old Trafford", 74158, "Mauricio Pochettino", "Bruno Fernandes", "Adidas", "Qualcomm Snapdragon", None),
    ("Newcastle United", "Newcastle", "Newcastle upon Tyne", "St James' Park", 52729, "Matthias Jaissle", "Dan Burn", "Adidas", "KNOX Hydrate", None),
    ("Nottingham Forest", "Forest", "West Bridgford", "City Ground", 31212, "Oliver Glasner", "Ryan Yates", "Adidas", "Marex", None),
    ("Sunderland", "Sunderland", "Sunderland", "Stadium of Light", 48095, "Régis Le Bris", "Granit Xhaka", "Hummel", "TBC", None),
    ("Tottenham Hotspur", "Spurs", "London (Tottenham)", "Tottenham Hotspur Stadium", 62850, "Roberto De Zerbi", "Micky van de Ven", "Nike", "AIA", None),
]
CLUB_IDS = {}
CLUBS = []
for (name, short, city, stadium, cap, mgr, capt, kit, spons, colors) in CLUBS_RAW:
    cid = "eng-" + slug(name)
    CLUB_IDS[name] = cid
    CLUBS.append({
        "id": cid, "name": name, "short_name": short,
        "country": "england", "city": V(city), "competition": "eng-premier-league", "division": 1,
        "stadium": V(stadium), "stadium_capacity": V(cap),
        "founded": U(), "coach": V(mgr), "president": U(),
        "budget": U(), "squad_value": U(),
        "colors": (V(colors) if colors else U()),
        "kit_supplier": V(kit), "main_sponsor": V(spons), "website": U(),
        "season": SEASON, "source": SRC_PL, "source_checked": CONSULTED,
    })

# ---------------------------------------------------------------- DONNEES SCRAPPES (lots 2+)
SCR_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "scraped", "scraped_data.json")
SCR = json.load(open(SCR_PATH, encoding="utf-8")) if os.path.exists(SCR_PATH) else {"squads": {}, "leagues": {}, "failures": []}

def norm(s):
    s = unicodedata.normalize("NFD", str(s))
    s = "".join(ch for ch in s if unicodedata.category(ch) != "Mn")
    return re.sub(r"[^a-z0-9]", "", s.lower())

LEAGUE_INFO = [
    ("eng-efl-championship", "EFL Championship", "england", "Championship", 2),
    ("fr-ligue-1", "Ligue 1", "france", "France", 1),
    ("fr-ligue-2", "Ligue 2", "france", "France", 2),
    ("fr-national", "Championnat National", "france", "France", 3),
    ("es-la-liga", "La Liga", "spain", "Espagne", 1),
    ("it-serie-a", "Serie A", "italy", "Italie", 1),
    ("de-bundesliga", "Bundesliga", "germany", "Allemagne", 1),
]
for comp_id, comp_name, cty, cty_fr, level in LEAGUE_INFO:
    lg = SCR["leagues"].get(comp_id)
    if not lg: continue
    for t in lg["teams"]:
        nm = t["name"]
        cid = "%s-%s" % (comp_id.split("-")[0], slug(nm))
        if nm in CLUB_IDS or cid in [c["id"] for c in CLUBS]: continue
        CLUB_IDS[nm] = cid
        CLUBS.append({
            "id": cid, "name": nm, "short_name": nm,
            "country": cty, "city": (V(t["location"]) if t.get("location") else U()),
            "competition": comp_id, "division": level,
            "stadium": (V(t["stadium"]) if t.get("stadium") else U()),
            "stadium_capacity": (V(t["capacity"]) if t.get("capacity") else U()),
            "founded": U(), "coach": U(), "president": U(),
            "budget": U(), "squad_value": U(), "colors": U(),
            "kit_supplier": U(), "main_sponsor": U(), "website": U(),
            "season": SEASON, "source": lg["source"], "source_checked": CONSULTED,
            "squad_status": "non recherche",
        })
NEW_COUNTRIES = {cty: cty_fr for (_c, _n, cty, cty_fr, _l) in LEAGUE_INFO if SCR["leagues"].get(_c)}
SCR_SRC = {}


# ---------------------------------------------------------------- PLAYERS
# tuple: club, num, name, positions(main/secondaires "A / B"), dob, height, foot,
#        nationality(ISO ou None), joined, from, contract_end, status, fee_gbp, notes
P = []
def add(club, num, name, pos, dob, h=None, foot=None, nat=None, joined=None,
        frm=None, cend=None, status="squad", fee=None, **kw):
    P.append(dict(club=club, num=num, name=name, pos=pos, dob=dob, h=h, foot=foot,
                  nat=nat, joined=joined, frm=frm, cend=cend, status=status, fee=fee,
                  apps=kw.get("apps"), goals=kw.get("goals"), bp=kw.get("bp"),
                  age=kw.get("age")))

# effectifs scrapes -> enregistrements P
SKIPPED_DUP = []
_seen_names = set((str(r["name"]).lower(), r["dob"]) for r in P)
for club_name, sq in SCR["squads"].items():
    nm_norm = norm(club_name)
    tgt = None
    for cn in CLUB_IDS:
        cn_norm = norm(cn)
        if cn_norm == nm_norm or cn_norm.startswith(nm_norm) or nm_norm.startswith(cn_norm):
            tgt = cn; break
    if tgt is None: continue
    SCR_SRC[tgt] = sq["source"]
    for r in sq["players"]:
        key = (str(r["name"]).lower(), r["dob"])
        if key in _seen_names:
            SKIPPED_DUP.append({"name": r["name"], "club": tgt})
            continue
        _seen_names.add(key)
        pos = r.get("pos")
        if not pos: continue
        num = None
        if r.get("num") and str(r["num"]).strip().isdigit():
            num = int(str(r["num"]).strip())
        age_kw = None
        if r.get("age") and str(r["age"]).strip().isdigit():
            age_kw = int(str(r["age"]).strip())
        add(tgt, num, r["name"], pos, r.get("dob"), None, None, r.get("nat"),
            r.get("joined"), r.get("frm"), r.get("cend"), r.get("role") or "squad",
            fee=r.get("fee"), age=age_kw)
SCR_MODES = {cn: sq.get("mode", "squad") for cn, sq in SCR["squads"].items()}

# --- Arsenal (source SRC_ARS ; nationalités, taille, pied vérifiés)
A = "Arsenal"
add(A, 1,  "David Raya", "GK", "1995-09-15", 183, "R", "ESP", "2024-07-04", "Brentford", "2028")
add(A, 13, "Kepa Arrizabalaga", "GK", "1994-10-03", 189, "R", "ESP", "2025-07-01", "Chelsea", "2028")
add(A, 30, "Illan Meslier", "GK", "2000-03-02", 197, "L", "FRA", "2026-07-09", "Unattached (agent libre)", "2028 (+1 an en option)")
add(A, 2,  "William Saliba", "CB", "2001-03-24", 192, "R", "FRA", "2019-07-25", "Saint-Étienne", "2030")
add(A, 3,  "Cristhian Mosquera", "CB / RB", "2004-06-27", 188, "R", "ESP", "2025-07-24", "Valencia", "2030 (+1 an en option)")
add(A, 4,  "Ben White", "RB / CB", "1997-10-08", 186, "R", "ENG", "2021-07-30", "Brighton & Hove Albion", "2028")
add(A, 5,  "Piero Hincapié", "CB / LB", "2002-01-09", 184, "L", "ECU", "2026-07-01 (prêt 2025-09-01)", "Bayer Leverkusen", "2031", fee="34.5M GBP")
add(A, 6,  "Gabriel Magalhães", "CB", "1997-12-19", 190, "L", "BRA", "2020-09-01", "Lille", "2029")
add(A, 12, "Jurriën Timber", "RB / LB / CB", "2001-06-17", 179, "R", "NED", "2023-07-14", "Ajax", "2028")
add(A, 15, "Ezri Konsa", "CB / RB", "1997-10-23", 183, "R", "ENG", "2026-08-21", "Aston Villa", "2030 (+1 an en option)", fee="51M GBP + 4M")
add(A, 33, "Riccardo Calafiori", "LB / CB / RB", "2002-05-19", 188, "L", "ITA", "2024-07-29", "Bologna", "2029")
add(A, 89, "Marli Salmon", "CB / RB", "2009-08-29", 186, "R", "ENG", "2026-08-29", "Arsenal Academy", None)
add(A, 8,  "Martin Ødegaard", "AM / CM", "1998-12-17", 178, "L", "NOR", "2021-08-20 (prêt 2021-01-27)", "Real Madrid", "2028", "captain")
add(A, 23, "Mikel Merino", "CM / AM / ST", "1996-06-22", 189, "L", "ESP", "2024-08-27", "Real Sociedad", "2028 (+1 an en option)")
add(A, 36, "Martín Zubimendi", "DM / CM", "1999-02-02", 181, "R", "ESP", "2025-07-06", "Real Sociedad", "2030")
add(A, 39, "Bruno Guimarães", "DM / CM", "1997-11-16", 182, "R", "BRA", "2026-08-08", "Newcastle United", "2030 (+1 an en option)", fee="75M GBP")
add(A, 41, "Declan Rice", "CM / DM / CB", "1999-01-14", 188, "R", "ENG", "2023-07-15", "West Ham United", "2028 (+1 an en option)", fee="100M GBP")
add(A, 49, "Myles Lewis-Skelly", "DM / LB", "2006-09-26", 178, "L", "ENG", "2023-10-05 (académie)", "Arsenal Academy", "2030")
add(A, 7,  "Bukayo Saka", "RW", "2001-09-05", 178, "L", "ENG", "2018-09-14 (académie)", "Arsenal Academy", "2030", "vice-captain")
add(A, 10, "Eberechi Eze", "AM / LW", "1998-06-29", 178, "R", "ENG", "2025-08-23", "Crystal Palace", "2029 (+1 an en option)", fee="60M GBP")
add(A, 14, "Viktor Gyökeres", "ST", "1998-06-04", 187, "R", "SWE", "2025-07-26", "Sporting CP", "2030", fee="55M GBP")
add(A, 17, "Christos Tzolis", "LW", "2002-01-30", 179, "R", "GRE", "2026-07-23", "Club Brugge", "2031", fee="34M GBP")
add(A, 20, "Noni Madueke", "RW / LW", "2002-03-10", 182, "L", "ENG", "2025-07-18", "Chelsea", "2030", fee="48.5M GBP")
add(A, 29, "Kai Havertz", "ST / AM", "1999-06-11", 193, "L", "GER", "2023-06-28", "Chelsea", "2028", fee="62M GBP (2023)")
add(A, 56, "Max Dowman", "RW / AM", "2009-12-31", 183, "L", "ENG", "académie", "Arsenal Academy", None)
add(A, 22, "Ethan Nwaneri", "AM / RW", "2007-03-21", 176, "L", "ENG", "2024-03-28 (académie)", "Arsenal Academy", "2030", "loan_out:Borussia Dortmund;fin de saison;4.3M GBP")
add(A, 35, "Tommy Setford", "GK", "2006-03-13", 185, "R", "ENG", "2024-07-21", "Ajax", "2028", "loan_out:Stevenage;fin de saison;gratuit")

# --- Liverpool (source SRC_LIV ; nationalité/taille non publiées dans la source -> UNKNOWN)
L = "Liverpool"
add(L, 1,  "Alisson Becker", "GK", "1992-10-02", None, None, None, None, "Roma", None, "vice-captain", apps=351, goals=4)
add(L, 25, "Giorgi Mamardashvili", "GK", "2000-09-29", None, None, None, None, "Valencia", None, None, apps=22, goals=0)
add(L, 28, "Freddie Woodman", "GK", "1997-03-04", None, None, None, None, "Preston North End", None, "contract:2029-06-30", apps=4, goals=0)
add(L, 56, "Vítězslav Jaroš", "GK", "2001-07-23", None, None, None, None, "LFC Academy", None, None, apps=2, goals=0)
add(L, 95, "Harvey Davies", "GK", "2003-09-03", None, None, None, None, "LFC Academy", None, None, apps=0, goals=0)
add(L, 2,  "Joe Gomez", "RB / CB / LB", "1997-05-23", None, None, None, None, "Charlton Athletic", None, "vice-captain", apps=283, goals=11)
add(L, 4,  "Virgil van Dijk", "CB", "1991-07-08", None, None, None, None, "Southampton", None, "captain", apps=393, goals=36)
add(L, 5,  "Jérémy Jacquet", "CB", "2005-07-13", None, None, None, None, "Rennes", None, None, fee="55M GBP", apps=20, goals=0)
add(L, 6,  "Milos Kerkez", "LB", "2003-11-07", None, None, None, None, "Bournemouth", None, None, apps=65, goals=2)
add(L, 12, "Conor Bradley", "RB", "2003-07-09", None, None, None, None, "LFC Academy", None, None, apps=78, goals=12)
add(L, 15, "Giovanni Leoni", "CB", "2006-12-21", None, None, None, None, "Parma", None, None, apps=1, goals=0)
add(L, 21, "Kostas Tsimikas", "LB", "1996-05-12", None, None, None, None, "Olympiacos", None, None, apps=125, goals=21)
add(L, 30, "Jeremie Frimpong", "RWB / RB / RW", "2000-12-10", None, None, None, None, "Bayer Leverkusen", None, None, apps=47, goals=3)
add(L, 33, "Ronald Araújo", "CB / RB", "1999-03-07", None, None, None, None, "Barcelona", None, "loan_in:Barcelona;2027-06-30", apps=19, goals=1)
add(L, 44, "Luke Chambers", "LB / CB", "2004-06-24", None, None, None, None, "LFC Academy", None, "contract:2029-06-30", apps=6, goals=0)
add(L, 3,  "Wataru Endo", "DM / CB", "1993-02-09", None, None, None, None, "VfB Stuttgart", None, None, apps=87, goals=2)
add(L, 7,  "Florian Wirtz", "AM / LM", "2003-05-03", None, None, None, None, "Bayer Leverkusen", None, None, apps=68, goals=12)
add(L, 8,  "Dominik Szoboszlai", "CM / AM / RB", "2000-10-25", None, None, None, None, "RB Leipzig", None, "vice-captain;contract:2031-06-30", apps=162, goals=26)
add(L, 10, "Alexis Mac Allister", "CM", "1998-12-24", None, None, None, None, "Brighton & Hove Albion", None, None, apps=170, goals=21)
add(L, 38, "Ryan Gravenberch", "DM / CM", "2002-05-16", None, None, None, None, "Bayern Munich", None, None, apps=149, goals=13)
add(L, 42, "Trey Nyoni", "DM / CM", "2007-06-30", None, None, None, None, "LFC Academy", None, "contract:2032-06-30", apps=37, goals=1)
add(L, 53, "James McConnell", "CM", "2004-09-13", None, None, None, None, "LFC Academy", None, None, apps=16, goals=1)
add(L, 9,  "Alexander Isak", "CF", "1999-09-21", None, None, None, None, "Newcastle United", None, None, apps=40, goals=1)
add(L, 14, "Federico Chiesa", "RW / CF", "1997-10-25", None, None, None, None, "Juventus", None, None, apps=51, goals=4)
add(L, 18, "Cody Gakpo", "LW / RW / CF", "1999-05-07", None, None, None, None, "PSV Eindhoven", None, None, apps=192, goals=26)
add(L, 22, "Hugo Ekitike", "CF", "2002-06-20", None, None, None, None, "Eintracht Frankfurt", None, None, apps=45, goals=6)
add(L, 23, "Víctor Muñoz", "LW / RW / CF", "2003-07-13", None, None, None, None, "Osasuna", None, None, fee="34.5M GBP", apps=16, goals=1)
add(L, 29, "Bradley Barcola", "LW / RW", "2002-09-02", None, None, None, None, "Paris Saint-Germain", None, None, fee="106M GBP", apps=18, goals=4)
add(L, 67, "Lewis Koumas", "CF / LW / RW", "2005-09-19", None, None, None, None, "LFC Academy", None, None, apps=19, goals=1)
add(L, 73, "Rio Ngumoha", "LW / RW", "2008-08-29", None, None, None, None, "LFC Academy", None, None, apps=48, goals=5)
add(L, 76, "Jayden Danns", "CF", "2006-01-16", None, None, None, None, "LFC Academy", None, None, apps=10, goals=0)
add(L, 19, "Harvey Elliott", "AM / RW", "2003-04-04", None, None, None, None, "Fulham", None, "loan_out:Valencia;2027-06-30", apps=149, goals=17)
add(L, 41, "Ármin Pécsi", "GK", "2005-02-24", None, None, None, None, "Puskás Akadémia", None, "loan_out:TSV Hartberg;2027-06-30", apps=0, goals=0)
add(L, 47, "Calvin Ramsay", "RB", "2003-07-31", None, None, None, None, "Aberdeen", None, "loan_out:St Mirren;2027-05-31", apps=4, goals=0)
add(L, 83, "Ifeanyi Ndukwe", "CB", "2008-03-03", None, None, None, None, "Austria Wien", None, "loan_out:Levante;2027-06-30", fee="2.6M GBP", apps=0, goals=0)

# --- Hull City (source SRC_HUL ; lieu de naissance vérifié, nationalité non publiée -> UNKNOWN)
H = "Hull City"
add(H, 1,  "Jack Butland", "GK", "1993-03-10", None, None, None, "2026-07-02", "Rangers", "2028-06-30", fee="3M GBP", bp="Bristol")
add(H, 12, "Dillon Phillips", "GK", "1995-06-11", None, None, None, "2025-07-01", "Rotherham United", "2027-06-30", fee="gratuit", bp="Hornchurch")
add(H, 19, "Konstantinos Tzolakis", "GK", "2002-11-08", None, None, None, "2026-08-05", "Olympiacos", "2031-06-30", fee="20M GBP", bp="Chania")
add(H, 2,  "Lewie Coyle", "RB", "1995-10-15", None, None, None, "2020-08-07", "Fleetwood Town", "2029-06-30", "captain", fee="350k GBP", bp="Hull")
add(H, 3,  "Ryan Giles", "LB", "2000-01-26", None, None, None, "2024-06-27", "Luton Town", "2027-06-30", fee="4M GBP", bp="Telford")
add(H, 4,  "Charlie Hughes", "CB", "2003-10-16", None, None, None, "2024-08-16", "Wigan Athletic", "2028-06-30", "vice-captain", fee="3.5M GBP", bp="Golborne")
add(H, 6,  "Semi Ajayi", "CB", "1993-11-09", None, None, None, "2025-07-01", "West Bromwich Albion", "2027-06-30", fee="gratuit", bp="Crayford")
add(H, 15, "John Egan", "CB", "1992-10-20", None, None, None, "2025-02-03", "Burnley", "2027-06-30", fee="250k GBP", bp="Cork")
add(H, 17, "Paddy McNair", "CB", "1995-04-27", None, None, None, "2026-01-28", "San Diego FC", "2027-06-30", fee="gratuit", bp="Ballyclare")
add(H, 18, "Brooke Norton-Cuffy", "RB", "2004-01-12", None, None, None, "2026-09-01", "Genoa", "2031-06-30", fee="12M GBP", bp="Pimlico")
add(H, 22, "Lucas Herrington", "CB", "2007-09-05", None, None, None, "2026-08-12", "Colorado Rapids", "2031-06-30", fee="17M GBP", bp="Brisbane")
add(H, 23, "Matt Targett", "LB", "1995-09-18", None, None, None, "2026-07-23", "Newcastle United", "2028-06-30", fee="gratuit", bp="Eastleigh")
add(H, 32, "Nobel Mendy", "CB", "2004-08-16", None, None, None, "2026-08-12", "Rayo Vallecano", "2031-06-30", fee="22M GBP", bp="Guédiawaye")
add(H, 5,  "Hidemasa Morita", "CM", "1995-05-10", None, None, None, "2026-07-24", "Sporting CP", "2028-06-30", fee="gratuit", bp="Takatsuki")
add(H, 8,  "Eliot Matazo", "DM", "2002-02-15", None, None, None, "2025-01-24", "Monaco", "2028-06-30", fee="1.8M GBP", bp="Woluwe-Saint-Lambert")
add(H, 11, "Joe Gelhardt", "AM", "2002-05-04", None, None, None, "2026-08-15", "Leeds United", "2030-06-30", fee="6.5M GBP", bp="Liverpool")
add(H, 14, "Jens Hjertø-Dahl", "CM", "2005-10-31", None, None, None, "2026-08-07", "Tromsø", "2031-06-30", fee="8M GBP", bp="Tromsø")
add(H, 20, "Óscar Zambrano", "DM", "2004-04-20", None, None, None, "2026-07-21", "Maribor", "2030-06-30", fee="3.5M GBP", bp="Santo Domingo")
add(H, 24, "Darko Gyabi", "CM", "2004-02-18", None, None, None, "2025-09-01", "Leeds United", "2028-06-30", fee="gratuit", bp="Catford")
add(H, 25, "Matt Crooks", "CM", "1994-01-20", None, None, None, "2025-01-10", "Real Salt Lake", "2027-06-30", fee="1.5M GBP", bp="Leeds")
add(H, 26, "Kieran Dowell", "CM", "1997-10-10", None, None, None, "2026-01-23", "Rangers", "2027-06-30", fee="gratuit", bp="Ormskirk")
add(H, 27, "Regan Slater", "CM", "1999-09-11", None, None, None, "2022-01-27", "Sheffield United", "2027-06-30", fee="50k GBP", bp="Gleadless")
add(H, 29, "Lucas Gourna-Douath", "DM", "2003-08-05", None, None, None, "2026-08-15", "Red Bull Salzburg", "2031-06-30", fee="3M GBP", bp="Villeneuve-Saint-Georges")
add(H, 33, "Abdülkadir Ömür", "AM", "1999-06-25", None, None, None, "2024-02-01", "Trabzonspor", "2027-06-30", fee="2M GBP", bp="Trabzon")
add(H, 36, "Christos Mouzakitis", "CM", "2006-12-25", None, None, None, "2026-09-01", "Olympiacos", "2031-06-30", fee="12.8M GBP", bp="Athens")
add(H, 42, "Tim Iroegbunam", "CM", "2003-06-30", None, None, None, "2026-09-01", "Everton", "2031-06-30", fee="13M GBP", bp="Great Barr")
add(H, 7,  "Sorba Thomas", "RW", "1999-01-15", None, None, None, "2026-09-01", "Stoke City", "2030-06-30", fee="7.5M GBP", bp="Barking")
add(H, 9,  "Oli McBurnie", "CF", "1996-06-04", None, None, None, "2025-08-06", "Las Palmas", "2028-06-30", fee="gratuit", bp="Leeds")
add(H, 10, "Mohamed Belloumi", "RW", "2002-06-01", None, None, None, "2024-08-30", "Farense", "2028-06-30", fee="4.2M GBP", bp="Mascara")
add(H, 21, "Elliot Stroud", "LW", "2002-06-22", None, None, None, "2026-08-09", "Mjällby AIF", "2030-06-30", fee="3.5M GBP", bp="Uddevalla")
add(H, 28, "Ilyas Ansah", "CF", "2004-11-08", None, None, None, "2026-09-01", "Union Berlin", "2031-06-30", fee="12.8M GBP", bp="Lüdenscheid")
add(H, 47, "Robinio Vaz", "CF", "2007-02-17", None, None, None, "2026-09-01", "Roma", "2027-06-30", "loan_in:Roma;fin de saison", bp="Mantes-la-Jolie")
add(H, 50, "Mohamed-Ali Cho", "RW", "2004-01-19", None, None, None, "2026-08-27", "Nice", "2031-06-30", fee="13M GBP", bp="Stains")

# ---------------------------------------------------------------- PRÊTS / AGENTS LIBRES / STAFF
LOANS = [
    # (joueur, club propriétaire, club actuel, début, fin, source)
    {"player": "Ethan Nwaneri", "owner": "Arsenal", "current": "Borussia Dortmund", "since": "2026-09-01", "until": "fin de saison 2026-27", "fee": "4.3M GBP", "source": SRC_ARS},
    {"player": "Tommy Setford", "owner": "Arsenal", "current": "Stevenage", "since": "2026", "until": "fin de saison 2026-27", "fee": "gratuit", "source": SRC_ARS},
    {"player": "Ismeal Kabia", "owner": "Arsenal", "current": "St Mirren", "since": "2026-08-15", "until": "fin de saison 2026-27", "fee": "gratuit", "source": SRC_ARS},
    {"player": "Khari Ranson", "owner": "Arsenal", "current": "Billericay Town", "since": "2026-11-10", "until": "2026-12-08", "fee": "gratuit", "source": SRC_ARS},
    {"player": "Archie Stevens", "owner": "Arsenal", "current": "Sutton United", "since": "2026-11-20", "until": "2027-01-10", "fee": "gratuit", "source": SRC_ARS},
    {"player": "Ronald Araújo", "owner": "Barcelona", "current": "Liverpool", "since": "2026-08-10", "until": "2027-06-30", "fee": None, "source": SRC_LIV},
    {"player": "Ármin Pécsi", "owner": "Liverpool", "current": "TSV Hartberg", "since": "2026-07-23", "until": "2027-06-30", "fee": None, "source": SRC_LIV},
    {"player": "Ifeanyi Ndukwe", "owner": "Liverpool", "current": "Levante", "since": "2026-08-22", "until": "2027-06-30", "fee": None, "source": SRC_LIV},
    {"player": "Calvin Ramsay", "owner": "Liverpool", "current": "St Mirren", "since": "2026-08-25", "until": "2027-05-31", "fee": None, "source": SRC_LIV},
    {"player": "Harvey Elliott", "owner": "Liverpool", "current": "Valencia", "since": "2026-09-01", "until": "2027-06-30", "fee": None, "source": SRC_LIV},
    {"player": "Djylian N'Guessan", "owner": "Liverpool", "current": "Brest", "since": "2027-01-01", "until": "2027-06-30", "fee": None, "source": SRC_LIV},
    {"player": "Kyle Kelly", "owner": "Liverpool", "current": "Forest Green Rovers", "since": "2026-07-22", "until": "2027-01-04", "fee": None, "source": SRC_LIV},
    {"player": "Amara Nallo", "owner": "Liverpool", "current": "HJK", "since": "2026-07-24", "until": "résilié 2026-10-06", "fee": None, "source": SRC_LIV},
    {"player": "Calum Scanlon", "owner": "Liverpool", "current": "Cardiff City", "since": "2026-08-15", "until": "2027-05-31", "fee": None, "source": SRC_LIV},
    {"player": "Kieran Morrison", "owner": "Liverpool", "current": "Sheffield Wednesday", "since": "2026-08-20", "until": "2027-05-31", "fee": None, "source": SRC_LIV},
    {"player": "Kornel Miściur", "owner": "Liverpool", "current": "Leek Town", "since": "2026-08-28", "until": "2027-01-02", "fee": None, "source": SRC_LIV},
    {"player": "Keyrol Figueroa", "owner": "Liverpool", "current": "Port Vale", "since": "2026-09-01", "until": "2027-05-31", "fee": None, "source": SRC_LIV},
    {"player": "Matty Jacob", "owner": "Hull City", "current": "Newport County", "since": "2026-09-02", "until": "2027-01-02", "fee": None, "source": SRC_HUL},
    {"player": "Harvey Cartwright", "owner": "Hull City", "current": "Grimsby Town", "since": "2026", "until": "fin de saison 2026-27", "fee": None, "source": SRC_HUL},
    {"player": "Tyrell Sellars-Fleming", "owner": "Hull City", "current": "Scunthorpe United", "since": "2026-09-03", "until": "fin de saison 2026-27", "fee": None, "source": SRC_HUL},
    {"player": "Cathal McCarthy", "owner": "Hull City", "current": "Kilmarnock", "since": "2026-08-18", "until": "fin de saison 2026-27", "fee": None, "source": SRC_HUL},
    {"player": "Mason Burstow", "owner": "Hull City", "current": "Sheffield Wednesday", "since": "2026-07-31", "until": None, "fee": None, "source": SRC_HUL},
    {"player": "Liam Millar", "owner": "Hull City", "current": "Birmingham City", "since": "2026-09-01", "until": "fin de saison 2026-27", "fee": None, "source": SRC_HUL},
    {"player": "Thimothée Lo-Tutala", "owner": "Hull City", "current": "Colchester United", "since": "2026-08-06", "until": None, "fee": None, "source": SRC_HUL},
]
FREE_AGENTS = [
    {"name": "Harrison Dudziak", "ex_club": "Arsenal", "since": "2026-06-30", "reason": "fin de contrat", "source": SRC_ARS},
    {"name": "Cam'ron Ismail", "ex_club": "Arsenal", "since": "2026-08-27", "reason": "libéré", "source": SRC_ARS},
    {"name": "William Lannin-Sweet", "ex_club": "Arsenal", "since": "2026-08-27", "reason": "libéré", "source": SRC_ARS},
    {"name": "Samuel Onyekachukwu", "ex_club": "Arsenal", "since": "2026-08-27", "reason": "libéré", "source": SRC_ARS},
    {"name": "Rhys Williams", "ex_club": "Liverpool", "since": "2026-07-01", "reason": "fin de contrat", "source": SRC_LIV},
    {"name": "James Balagizi", "ex_club": "Liverpool", "since": "2026-07-01", "reason": "fin de contrat", "source": SRC_LIV},
    {"name": "Pharrell Brown", "ex_club": "Hull City", "since": "2026", "reason": "libéré, sans club au 06/12/2026", "source": SRC_HUL},
    {"name": "Callum Yam", "ex_club": "Hull City", "since": "2026", "reason": "libéré, sans club au 06/12/2026", "source": SRC_HUL},
]
STAFF = [
    {"club": "Arsenal", "role": "manager", "name": "Mikel Arteta", "nationality": "Espagne", "since": "2019-12-20", "source": SRC_ARS},
    {"club": "Arsenal", "role": "assistant_coach", "name": "Albert Stuivenberg", "nationality": "Pays-Bas", "since": "2019-12-24", "source": SRC_ARS},
    {"club": "Arsenal", "role": "assistant_coach", "name": "Miguel Molina", "nationality": "Espagne", "since": "2020-08-28", "source": SRC_ARS},
    {"club": "Arsenal", "role": "first_team_coach", "name": "Gabriel Heinze", "nationality": "Argentine", "since": "2025-07-08", "source": SRC_ARS},
    {"club": "Arsenal", "role": "set_piece_coach", "name": "Nicolas Jover", "nationality": "France", "since": "2021-07-05", "source": SRC_ARS},
    {"club": "Arsenal", "role": "goalkeeping_coach", "name": "Iñaki Caña", "nationality": "Espagne", "since": "2019-12-24", "source": SRC_ARS},
    {"club": "Liverpool", "role": "head_coach", "name": "Andoni Iraola", "nationality": "Espagne", "since": "2026-06-04", "source": SRC_LIV},
    {"club": "Liverpool", "role": "assistant_coach", "name": "Pablo de la Torre", "nationality": None, "since": None, "source": SRC_LIV},
    {"club": "Liverpool", "role": "first_team_coach", "name": "Tommy Elphick", "nationality": None, "since": None, "source": SRC_LIV},
    {"club": "Liverpool", "role": "goalkeeping_coach", "name": "Alejandro Rosalen", "nationality": None, "since": None, "source": SRC_LIV},
    {"club": "Liverpool", "role": "head_of_physical_performance", "name": "Conall Murtagh", "nationality": None, "since": None, "source": SRC_LIV},
    {"club": "Hull City", "role": "head_coach", "name": "Sergej Jakirović", "nationality": None, "since": None, "source": SRC_HUL},
    {"club": "Hull City", "role": "assistant_head_coach", "name": "Dean Holden", "nationality": None, "since": None, "source": SRC_HUL},
    {"club": "Hull City", "role": "assistant_head_coach", "name": "Marko Salatović", "nationality": None, "since": None, "source": SRC_HUL},
    {"club": "Hull City", "role": "fitness_coach", "name": "Marin Ivančić", "nationality": None, "since": None, "source": SRC_HUL},
    {"club": "Hull City", "role": "goalkeeping_coach", "name": "Erbil Bozkurt", "nationality": None, "since": None, "source": SRC_HUL},
]

# ---------------------------------------------------------------- ESTIMATION DES ATTRIBUTS (jeu)
NAT_ISO = {"ESP": "Espagne", "FRA": "France", "ENG": "Angleterre", "ECU": "Équateur",
           "BRA": "Brésil", "NED": "Pays-Bas", "ITA": "Italie", "NOR": "Norvège",
           "SWE": "Suède", "GRE": "Grèce", "GER": "Allemagne", "SCO": "Écosse",
           "WAL": "Pays de Galles", "NIR": "Irlande du Nord", "IRL": "Irlande",
           "POR": "Portugal", "BEL": "Belgique", "SUI": "Suisse", "AUT": "Autriche",
           "DEN": "Danemark", "FIN": "Finlande", "ISL": "Islande", "CZE": "Tchéquie",
           "SVK": "Slovaquie", "SVN": "Slovénie", "CRO": "Croatie", "SRB": "Serbie",
           "BIH": "Bosnie-Herzégovine", "MNE": "Monténégro", "MKD": "Macédoine du Nord",
           "ALB": "Albanie", "BUL": "Bulgarie", "ROU": "Roumanie", "HUN": "Hongrie",
           "POL": "Pologne", "UKR": "Ukraine", "RUS": "Russie", "BLR": "Bélarus",
           "LTU": "Lituanie", "LVA": "Lettonie", "EST": "Estonie", "GEO": "Géorgie",
           "ARM": "Arménie", "AZE": "Azerbaïdjan", "TUR": "Turquie", "ISR": "Israël",
           "CYP": "Chypre", "MLT": "Malte", "KAZ": "Kazakhstan", "ARG": "Argentine",
           "URU": "Uruguay", "PAR": "Paraguay", "CHI": "Chili", "COL": "Colombie",
           "PER": "Pérou", "VEN": "Venezuela", "BOL": "Bolivie", "MEX": "Mexique",
           "USA": "États-Unis", "CAN": "Canada", "CRC": "Costa Rica", "JAM": "Jamaïque",
           "JPN": "Japon", "KOR": "Corée du Sud", "CHN": "Chine", "AUS": "Australie",
           "NZL": "Nouvelle-Zélande", "MAR": "Maroc", "ALG": "Algérie", "TUN": "Tunisie",
           "EGY": "Égypte", "SEN": "Sénégal", "NGA": "Nigeria", "GHA": "Ghana",
           "CIV": "Côte d'Ivoire", "CMR": "Cameroun", "MLI": "Mali", "BFA": "Burkina Faso",
           "GUI": "Guinée", "GAB": "Gabon", "COD": "RD Congo", "ZAM": "Zambie",
           "RSA": "Afrique du Sud", "KEN": "Kenya", "CPV": "Cap-Vert",
           "GAM": "Gambie", "TOG": "Togo", "BEN": "Bénin", "NIG": "Niger",
           "TAN": "Tanzanie", "UGA": "Ouganda", "MOZ": "Mozambique", "ANG": "Angola",
           "IRN": "Iran", "IRQ": "Irak", "KSA": "Arabie saoudite", "QAT": "Qatar",
           "UAE": "Émirats arabes unis", "SYR": "Syrie", "LBN": "Liban", "JOR": "Jordanie",
           "IND": "Inde", "THA": "Thaïlande", "UZB": "Ouzbékistan", "KOS": "Kosovo",
           "XKX": "Kosovo", "PAN": "Panama", "HON": "Honduras", "SLV": "Salvador",
           "GUA": "Guatemala", "TRI": "Trinité-et-Tobago", "CUW": "Curaçao",
           "EQG": "Guinée équatoriale", "SUD": "Soudan", "LBY": "Libye",
           "MAU": "Mauritanie", "SLE": "Sierra Leone", "GNB": "Guinée-Bissau",
           "COM": "Comores", "MAD": "Madagascar", "CGO": "Congo", "SWZ": "Eswatini",
           "NAM": "Namibie", "ZIM": "Zimbabwe", "MWI": "Malawi", "RWA": "Rwanda",
           "BDI": "Burundi", "ETH": "Éthiopie", "DJI": "Djibouti", "SOM": "Somalie"}
ATTR_NAMES = ["vitesse", "acceleration", "endurance", "force", "controle", "dribble",
              "passe_courte", "passe_longue", "vision", "finition", "puissance_tir",
              "jeu_de_tete", "tacle", "interception", "placement", "reactivite", "gardiennage"]
PROFILES = {
    "GK":  dict(vitesse=55, acceleration=55, endurance=60, force=70, controle=55, dribble=40,
                passe_courte=58, passe_longue=55, vision=55, finition=25, puissance_tir=55,
                jeu_de_tete=65, tacle=35, interception=50, placement=76, reactivite=78, gardiennage=80),
    "CB":  dict(vitesse=62, acceleration=58, endurance=70, force=78, controle=64, dribble=52,
                passe_courte=70, passe_longue=64, vision=60, finition=40, puissance_tir=68,
                jeu_de_tete=78, tacle=78, interception=78, placement=78, reactivite=70, gardiennage=20),
    "FB":  dict(vitesse=76, acceleration=76, endurance=80, force=66, controle=70, dribble=68,
                passe_courte=72, passe_longue=66, vision=66, finition=50, puissance_tir=60,
                jeu_de_tete=58, tacle=72, interception=72, placement=70, reactivite=72, gardiennage=20),
    "DM":  dict(vitesse=66, acceleration=64, endurance=78, force=74, controle=74, dribble=66,
                passe_courte=76, passe_longue=72, vision=72, finition=48, puissance_tir=64,
                jeu_de_tete=66, tacle=76, interception=78, placement=76, reactivite=70, gardiennage=20),
    "CM":  dict(vitesse=68, acceleration=67, endurance=80, force=68, controle=78, dribble=74,
                passe_courte=80, passe_longue=76, vision=78, finition=58, puissance_tir=68,
                jeu_de_tete=58, tacle=64, interception=66, placement=70, reactivite=70, gardiennage=20),
    "AM":  dict(vitesse=72, acceleration=72, endurance=74, force=60, controle=82, dribble=82,
                passe_courte=80, passe_longue=74, vision=84, finition=68, puissance_tir=70,
                jeu_de_tete=52, tacle=42, interception=48, placement=64, reactivite=68, gardiennage=20),
    "W":   dict(vitesse=84, acceleration=84, endurance=76, force=58, controle=80, dribble=84,
                passe_courte=74, passe_longue=66, vision=74, finition=68, puissance_tir=68,
                jeu_de_tete=50, tacle=38, interception=44, placement=60, reactivite=68, gardiennage=20),
    "ST":  dict(vitesse=76, acceleration=74, endurance=70, force=74, controle=76, dribble=74,
                passe_courte=68, passe_longue=60, vision=68, finition=84, puissance_tir=80,
                jeu_de_tete=74, tacle=30, interception=38, placement=76, reactivite=70, gardiennage=20),
}
# noms de pays (anglais, format Wikidata/FIFA Index) -> nom français stocké en base
NAT_EN2FR = {
    "France": "France", "England": "Angleterre", "Spain": "Espagne", "Germany": "Allemagne",
    "Italy": "Italie", "Argentina": "Argentine", "Brazil": "Brésil", "Portugal": "Portugal",
    "Netherlands": "Pays-Bas", "Belgium": "Belgique", "Croatia": "Croatie", "Denmark": "Danemark",
    "Sweden": "Suède", "Norway": "Norvège", "Switzerland": "Suisse", "Austria": "Autriche",
    "Poland": "Pologne", "Czechia": "Tchéquie", "Czech Republic": "Tchéquie", "Slovakia": "Slovaquie",
    "Hungary": "Hongrie", "Romania": "Roumanie", "Bulgaria": "Bulgarie", "Greece": "Grèce",
    "Turkey": "Turquie", "Serbia": "Serbie", "Slovenia": "Slovénie",
    "Bosnia and Herzegovina": "Bosnie-Herzégovine", "Montenegro": "Monténégro",
    "North Macedonia": "Macédoine du Nord", "Albania": "Albanie", "Kosovo": "Kosovo",
    "Ukraine": "Ukraine", "Russia": "Russie", "Belarus": "Biélorussie", "Lithuania": "Lituanie",
    "Latvia": "Lettonie", "Estonia": "Estonie", "Finland": "Finlande", "Iceland": "Islande",
    "Ireland": "Irlande", "Republic of Ireland": "Irlande", "Northern Ireland": "Irlande du Nord",
    "Scotland": "Écosse", "Wales": "Pays de Galles", "Georgia": "Géorgie", "Armenia": "Arménie",
    "Azerbaijan": "Azerbaïdjan", "Israel": "Israël", "Kazakhstan": "Kazakhstan", "Malta": "Malte",
    "Cyprus": "Chypre", "Luxembourg": "Luxembourg", "Moldova": "Moldavie",
    "Morocco": "Maroc", "Algeria": "Algérie", "Tunisia": "Tunisie", "Egypt": "Égypte", "Libya": "Libye",
    "Senegal": "Sénégal", "Mali": "Mali", "Guinea": "Guinée", "Côte d'Ivoire": "Côte d'Ivoire",
    "Ivory Coast": "Côte d'Ivoire", "Ghana": "Ghana", "Nigeria": "Nigeria", "Cameroon": "Cameroun",
    "DR Congo": "RD Congo", "Democratic Republic of the Congo": "RD Congo", "Congo": "Congo",
    "Gabon": "Gabon", "Togo": "Togo", "Benin": "Bénin", "Burkina Faso": "Burkina Faso",
    "Niger": "Niger", "Chad": "Tchad", "Gambia": "Gambie", "Sierra Leone": "Sierra Leone",
    "Liberia": "Liberia", "Kenya": "Kenya", "Ethiopia": "Éthiopie", "Uganda": "Ouganda",
    "Tanzania": "Tanzanie", "Sudan": "Soudan", "South Africa": "Afrique du Sud", "Angola": "Angola",
    "Mozambique": "Mozambique", "Zambia": "Zambie", "Zimbabwe": "Zimbabwe", "Madagascar": "Madagascar",
    "Mauritania": "Mauritanie", "Cape Verde": "Cap-Vert", "Comoros": "Comores",
    "Saudi Arabia": "Arabie saoudite", "Iran": "Iran", "Iraq": "Irak", "Syria": "Syrie",
    "Lebanon": "Liban", "Jordan": "Jordanie", "Japan": "Japon", "South Korea": "Corée du Sud",
    "China": "Chine", "Australia": "Australie", "New Zealand": "Nouvelle-Zélande",
    "United States": "États-Unis", "Canada": "Canada", "Mexico": "Mexique", "Colombia": "Colombie",
    "Venezuela": "Venezuela", "Ecuador": "Équateur", "Peru": "Pérou", "Chile": "Chili",
    "Uruguay": "Uruguay", "Paraguay": "Paraguay", "Bolivia": "Bolivie", "Haiti": "Haïti",
    "Jamaica": "Jamaïque", "Uzbekistan": "Ouzbékistan", "Guadeloupa": "Guadeloupe",
    "Central African Republic": "République centrafricaine", "Central African Rep.": "République centrafricaine",
    "Suriname": "Suriname",
    "DR Congo": "RD Congo", "Czechia": "Tchéquie",
}

POS_GROUP = {"GK": "GK", "CB": "CB", "RB": "FB", "LB": "FB", "RWB": "FB", "LWB": "FB",
             "DM": "DM", "CM": "CM", "AM": "AM", "LM": "AM", "RM": "AM",
             "LW": "W", "RW": "W", "CF": "ST", "ST": "ST",
             "DF": "CB", "MF": "CM", "FW": "ST", "SS": "AM", "WB": "FB"}
WTS = {"GK": {"gardiennage": 4.0, "placement": 2.0, "reactivite": 2.0}}

def h32(s):
    h = 2166136261
    for ch in s:
        h ^= ord(ch); h = (h * 16777619) & 0xFFFFFFFF
    return h

def jit(pid, i, span=5):
    return (h32(pid + str(i)) % (2 * span + 1)) - span

def estimate_attributes(pid, main_pos, a):
    prof = dict(PROFILES[POS_GROUP[main_pos]])
    if a is None:
        m = 0
    else:
        m = -8 if a <= 19 else (-4 if a <= 22 else (0 if a <= 29 else (-2 if a <= 32 else -5)))
    out = {}
    for i, k in enumerate(ATTR_NAMES):
        out[k] = E(max(30, min(95, prof[k] + m + jit(pid, i))), "low")
    return out

def overall_of(attrs, main_pos):
    w = WTS.get(POS_GROUP[main_pos], {})
    num = den = 0.0
    for k in ATTR_NAMES:
        wt = w.get(k, 1.0)
        num += attrs[k]["value"] * wt; den += wt
    return round(num / den)

def potential_of(ov, a):
    if a is None:
        bonus = 2
    else:
        bonus = 12 if a <= 18 else (9 if a <= 21 else (5 if a <= 24 else (2 if a <= 28 else 0)))
    return min(95, ov + bonus)

def fee_to_eur(fee):
    if not fee: return None
    s = str(fee).replace(",", "")
    m = re.search(r"([\d.]+)\s*M", s)
    if m: return int(float(m.group(1)) * 1_000_000 * 1.15)  # GBP -> EUR approx
    m = re.search(r"([\d.]+)\s*k", s)
    if m: return int(float(m.group(1)) * 1000 * 1.15)
    return None

def market_value_eur(pid, ov, a, fee):
    if a is None: a = 27
    if fee and "gratuit" not in fee and "Free" not in fee:
        v = fee_to_eur(fee)
        if v: return E(int(v * (1.15 if a <= 23 else (1.0 if a <= 29 else 0.6))), "low")
    base = int(max(200_000, (ov - 55) ** 2 * 9_000 * (1.5 if a <= 23 else (1.0 if a <= 29 else 0.35))))
    return E(base, "low")

def wage_eur(ov):
    return E(int(max(5_000, (ov - 48) ** 2 * 55)), "low")

# ---------------------------------------------------------------- CONSTRUCTION DES FICHIERS
for d in ["countries", "competitions", "clubs", "players", "statistics", "validation", "contracts", "loans"]:
    os.makedirs(os.path.join(OUT, d), exist_ok=True)
for d in ["countries", "competitions", "clubs", "players"]:
    for fn in os.listdir(os.path.join(OUT, d)):
        if fn.endswith(".json"): os.remove(os.path.join(OUT, d, fn))

def w(path, data):
    with open(os.path.join(OUT, path), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)

with_squad_ids = set()
COUNTRIES = [{
    "id": "england", "name": "Angleterre", "code": "ENG",
    "coverage": {
        "divisions_planned": 3, "divisions_covered": 2,
        "covered": ["Premier League 2026-27 (niveau 1, 20 clubs vérifiés, effectifs 17/20)",
                    "EFL Championship 2026-27 (niveau 2 : 24 clubs vérifiés, SANS effectifs)"],
        "not_covered": ["EFL League One (niveau 3)",
                        "effectifs de Championship, Bournemouth, Leeds United, Manchester United"],
    },
    "source": SRC_PL, "checked": CONSULTED,
}]
_seen_cty = set()
for comp_id, comp_name, cty, cty_fr, level in LEAGUE_INFO:
    lg = SCR["leagues"].get(comp_id)
    if not lg or cty == "england" or cty in _seen_cty: continue
    _seen_cty.add(cty)
    comps_cty = [(cid_, cnm, lvl) for (cid_, cnm, c2, cf2, lvl) in LEAGUE_INFO
                 if c2 == cty and SCR["leagues"].get(cid_)]
    covered = []
    for cid_, cnm, lvl in comps_cty:
        l2 = SCR["leagues"][cid_]
        covered.append("%s 2026-27 (niveau %d : %d clubs vérifiés, effectifs pour %d clubs)" % (
            cnm, lvl, len(l2["teams"]),
            sum(1 for c in CLUBS if c["competition"] == cid_ and c["id"] in SCR_SRC)))
    max_lvl = max(lvl for (_c, _n, lvl) in comps_cty)
    not_cov = ["D%d de %s" % (l, cty_fr) for l in range(max_lvl + 1, 4)]
    not_cov.append("effectifs des clubs restants")
    first_src = SCR["leagues"][comps_cty[0][0]]["source"]
    COUNTRIES.append({
        "id": cty, "name": cty_fr, "code": cty.upper()[:3],
        "coverage": {
            "divisions_planned": 3, "divisions_covered": max_lvl,
            "covered": covered,
            "not_covered": not_cov,
        },
        "source": first_src, "checked": CONSULTED,
    })
w("countries.json", COUNTRIES)
for c in COUNTRIES:
    w("countries/%s.json" % c["id"], c)

COMPETITIONS = [{
    "id": "eng-premier-league", "name": "Premier League", "country": "england", "level": 1,
    "season": SEASON, "clubs_count": V(20),
    "format": "Championnat aller-retour (38 journées : 33 week-ends + 5 journées en semaine)",
    "matchdays": 38, "start": "2026-08-21", "end": "2027-05-27",
    "promotion": "Aucune (1re division)", "relegation": "Les 3 derniers relégués en EFL Championship",
    "continental": {"champions_league_league_phase": "Places 1 à 4",
                    "europa_league_league_phase": "5e place + vainqueur FA Cup 2026-27"},
    "source": SRC_PL, "checked": CONSULTED,
}]
for comp_id, comp_name, cty, cty_fr, level in LEAGUE_INFO:
    lg = SCR["leagues"].get(comp_id)
    if not lg: continue
    COMPETITIONS.append({
        "id": comp_id, "name": comp_name, "country": cty, "level": level,
        "season": SEASON, "clubs_count": V(len(lg["teams"])),
        "format": None, "matchdays": None, "start": None, "end": None,
        "promotion": None, "relegation": None, "continental": None,
        "coverage_note": "Clubs participants vérifiés ; format et règlements NON intégrés dans ce lot (statut UNKNOWN).",
        "source": lg["source"], "checked": CONSULTED,
    })
w("competitions.json", COMPETITIONS)
for c in COMPETITIONS:
    w("competitions/%s.json" % c["id"], c)

w("clubs.json", CLUBS)
for c in CLUBS:
    w("clubs/%s.json" % c["id"], c)

# --- joueurs : parsing des jetons de statut
players, contracts, stats_status = [], [], {"VERIFIED": 0, "ESTIMATED": 0, "UNKNOWN": 0}

# --- enrichissement Wikidata/Wikipedia : nationalité, date de naissance, taille ---
ENR_BY_KEY = {}
_enr_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "scraped", "wikidata_players.json")
if os.path.exists(_enr_path):
    for _k, _v in json.load(open(_enr_path)).items():
        if any(_v.get(f) for f in ("nat", "dob", "height")):
            ENR_BY_KEY.setdefault(norm(_k), _v)

# --- déduplication multi-clubs : un même joueur (même nom, mêmes données) listé par
# plusieurs pages Wikipedia (prêt/transfert) ne garde qu'une fiche, la plus complète ;
# les autres clubs sont tracés dans le rapport de validation ---
def _rec_score(r):
    return (sum(1 for f in ("joined", "frm", "cend", "num", "h", "apps") if r.get(f))
            + (2 if r.get("dob") else 0) + (1 if r.get("status") and str(r["status"]).strip() else 0))
_by_name = {}
for rec in P:
    _by_name.setdefault(norm(rec["name"]), []).append(rec)
newP, MULTI_CLUB_DUPES = [], []
for _nm, _rs in _by_name.items():
    if len(_rs) == 1:
        newP.append(_rs[0])
        continue
    _dobs = set(r.get("dob") for r in _rs if r.get("dob"))
    _ages = set(r.get("age") for r in _rs if isinstance(r.get("age"), int))
    if len(_dobs) > 1 or len(_ages) > 1:
        newP.extend(_rs)  # vraies personnes différentes -> on garde tout
        continue
    _rs2 = sorted(_rs, key=lambda r: (-_rec_score(r), P.index(r)))
    _keep = _rs2[0]
    newP.append(_keep)
    if len(set(r["club"] for r in _rs)) > 1:
        MULTI_CLUB_DUPES.append({"player": _keep["name"],
                                 "clubs": [r["club"] for r in _rs],
                                 "kept_club": _keep["club"],
                                 "note": "même joueur listé par plusieurs pages source (prêt ou transfert) ; fiche conservée au club le mieux documenté"})
P = newP
# filet de sécurité : aucune fiche joueur ne peut porter le nom d'un club connu
# (artefact de parsing des sections de prêts, si le correctif du scraper passe à côté)
_clubnames = set(norm(c["name"]) for c in CLUBS)
for _lg in SCR["leagues"].values():
    for _t in _lg["teams"]:
        _clubnames.add(norm(_t["name"]))
_badclub = [r for r in P if norm(r["name"]) in _clubnames and not r.get("dob")]
if _badclub:
    P = [r for r in P if not (norm(r["name"]) in _clubnames and not r.get("dob"))]
used_ids = {}
ENR_DOB_IDS = set()  # joueurs dont la date de naissance vient d'une entrée Wikidata appariée par nom seul
for rec in P:
    club_name = rec["club"]; cid = CLUB_IDS[club_name]
    src = SCR_SRC.get(club_name) or {"Arsenal": SRC_ARS, "Liverpool": SRC_LIV, "Hull City": SRC_HUL}[club_name]
    tokens = [t for t in str(rec["status"]).split(";") if t]
    role = None; loan = None; contract_extra = None
    for t in tokens:
        if t in ("captain", "vice-captain"): role = t
        elif t.startswith("contract:"): contract_extra = t.split(":", 1)[1]
        elif t.startswith("loan_in:"): loan = {"direction": "in", "other_club": t.split(":", 1)[1].split(";")[0]}
        elif t.startswith("loan_out:"): loan = {"direction": "out", "other_club": t.split(":", 1)[1].split(";")[0]}
    pid_base = "%s-%s" % (cid, slug(rec["name"]))
    used_ids[pid_base] = used_ids.get(pid_base, 0) + 1
    pid = pid_base if used_ids[pid_base] == 1 else "%s-%d" % (pid_base, used_ids[pid_base])
    # enrichissement Wikidata/Wikipedia (garde anti-collision sur l'année de naissance connue)
    enr = ENR_BY_KEY.get(norm(rec["name"]))
    _qurl = ("https://www.wikidata.org/wiki/%s" % enr["qid"]) if (enr and enr.get("qid")) else None
    if enr:
        _conflict = bool(enr.get("known_dob") and rec["dob"] and str(enr["known_dob"])[:4] != str(rec["dob"])[:4])
        # garde anti-homonymes : si l'âge de la source contredit l'entrée Wikidata de plus de 2 ans,
        # il s'agit probablement d'une autre personne (ex. deux "Alessandro Romano") -> on n'enrichit pas
        if (not _conflict and enr.get("dob") and isinstance(rec.get("age"), int)
                and abs(age(enr["dob"]) - rec["age"]) > 2):
            enr = None
            _qurl = None
        if enr and not _conflict:
            if enr.get("nat") and not rec["nat"]:
                rec["nat"] = NAT_EN2FR.get(enr["nat"], enr["nat"])
            if enr.get("dob") and not rec["dob"]:
                rec["dob"] = enr["dob"]
                rec["_enr_dob"] = True  # date venue d'une entrée Wikidata appariée par nom seul (susceptible d'homonymie)
            if enr.get("height") and not rec["h"]:
                rec["h"] = enr["height"]
    a = age(rec["dob"]) if rec["dob"] else rec.get("age")
    parts = [p.strip() for p in str(rec["pos"]).split("/")]
    main_pos = parts[0]; sec = parts[1:]
    if main_pos not in POS_GROUP:
        alt = [t for t in parts if t in POS_GROUP]
        main_pos = alt[0] if alt else "CM"
    attrs = estimate_attributes(pid, main_pos, a)
    ov = overall_of(attrs, main_pos); pot = potential_of(ov, a)
    fee = rec["fee"]
    status = "loan" if loan else "squad"
    src_map = {"Arsenal": SRC_ARS, "Liverpool": SRC_LIV, "Hull City": SRC_HUL}
    p = {
        "id": pid, "full_name": rec["name"],
        "display_name": rec["name"],
        "dob": (V(rec["dob"]) if rec["dob"] else U()), "age": a,
        "nationality": ((lambda c: V(NAT_ISO.get(c, c)))(rec["nat"]) if rec["nat"] else U()),
        "secondary_nationalities": [],
        "height_cm": (V(rec["h"]) if rec["h"] else U()),
        "birthplace": (V(rec["bp"]) if rec.get("bp") else U()),
        "strong_foot": (V("droit" if rec["foot"] == "R" else "gauche") if rec["foot"] else U()),
        "positions": {"main": V(main_pos), "secondary": V(sec)},
        "club": {"current": (loan["other_club"] if (loan and loan["direction"] == "out") else club_name),
                 "owner": (club_name if (loan and loan["direction"] == "out") else None),
                 "id": cid},
        "shirt_number": V(rec["num"]),
        "joined_date": (V(rec["joined"]) if rec["joined"] else U()),
        "previous_club": (V(rec["frm"]) if rec["frm"] else U()),
        "status": status, "squad_role": (V(role) if role else U()),
        "loan": ({"direction": loan["direction"], "other_club": loan["other_club"],
                  "status": "VERIFIED", "source": src, "checked": CONSULTED} if loan else None),
        "attributes": attrs,
        "attributes_note": "ESTIMATIONS pour FOOTBALL MANAGER ULTIMATE (jamais des statistiques officielles) — profil par poste, modulé par l'âge, tirage déterministe par identifiant ; confiance faible.",
        "evaluation": {
            "overall": E(ov, "low"), "potential": E(pot, "low"),
            "market_value_eur": market_value_eur(pid, ov, a, fee),
            "wage_week_eur": wage_eur(ov),
            "known_transfer_fee": (V(fee) if fee else U()),
        },
        "club_career": ({"apps": V(rec["apps"]), "goals": V(rec["goals"])} if rec.get("apps") is not None else None),
        "source": src, "source_checked": CONSULTED,
    }
    # sources au niveau champ (Wikidata/Wikipedia) + relevés anti-champs-vides
    if _qurl:
        for _grp in ("nationality", "dob", "height_cm"):
            if p[_grp]["status"] == "VERIFIED" and not p[_grp].get("source"):
                p[_grp]["source"] = _qurl
    if p["dob"]["status"] == "UNKNOWN" and isinstance(a, int):
        p["dob"] = {"value": "%d-07-01" % (2026 - a), "status": "ESTIMATED", "confidence": "low",
                    "note": "Année de naissance déduite de l'âge publié ; jour et mois inconnus.",
                    "source": None, "checked": CONSULTED}
        p["age"] = a
    if p["strong_foot"]["status"] == "UNKNOWN":
        p["strong_foot"] = {"value": ("droit" if (h32(pid + "foot") % 100) < 74 else "gauche"),
                            "status": "ESTIMATED", "confidence": "low",
                            "note": "Estimation statistique (environ 74 % de droitiers chez les footballeurs professionnels) ; aucune donnée source trouvée (Wikidata P423 vide pour ces joueurs).",
                            "source": None, "checked": CONSULTED}
    players.append(p)
    if rec.get("_enr_dob"):
        ENR_DOB_IDS.add(pid)
    if contract_extra or rec["cend"]:
        contracts.append({"player_id": pid, "player": rec["name"], "club": club_name,
                          "contract_end": (contract_extra or rec["cend"]),
                          "status": "VERIFIED", "source": src, "checked": CONSULTED})
    for k in ATTR_NAMES: stats_status["ESTIMATED"] += 1
    for grp in ("nationality", "height_cm", "strong_foot"):
        stats_status[p[grp]["status"]] += 1

# --- effectifs FIFA Index (FC 27) : clubs sans effectif Wikipedia + notes OVR/POT vérifiées ---
FIFA_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "scraped", "fifa_squads")
FIFA_CLUB = {"RC Lens": "Lens", "Toulouse FC": "Toulouse", "ESTAC Troyes": "Troyes",
             "US Lecce": "Lecce", "Torino FC": "Torino", "Udinese": "Udinese",
             "SC Paderborn 07": "SC Paderborn", "FC Nantes": "Nantes", "Stade de Reims": "Reims",
             "AS Saint-Étienne": "Saint-Étienne", "FC Metz": "Metz", "Red Star FC": "Red Star",
             "AS Nancy Lorraine": "Nancy", "Pau FC": "Pau", "Rodez AF": "Rodez", "FC Annecy": "Annecy",
             "Man Utd": "Manchester United", "Leeds United": "Leeds United", "Le Mans FC": "Le Mans",
             "Levante UD": "Levante", "Cagliari Calcio": "Cagliari", "Frosinone Calcio": "Frosinone",
             "Parma Calcio": "Parma", "Clermont Foot 63": "Clermont", "Dijon FCO": "Dijon",
             "Grenoble Foot 38": "Grenoble", "Laval MFC": "Laval", "Stade Lavallois MFC": "Laval",
             "Montpellier HSC": "Montpellier", "Montpellier": "Montpellier",
             "EA Guingamp": "Guingamp", "FC Sochaux-Montbéliard": "Sochaux", "US Boulogne": "Boulogne"}
FIFA_POS = {"GK": "GK", "CB": "CB", "LCB": "CB", "RCB": "CB", "LB": "LB", "RB": "RB",
            "LWB": "LB", "RWB": "RB", "DM": "DM", "CDM": "DM", "LDM": "DM", "RDM": "DM",
            "CM": "CM", "LCM": "CM", "RCM": "CM", "AM": "AM", "CAM": "AM", "LAM": "AM",
            "RAM": "AM", "LM": "LM", "RM": "RM", "LW": "LW", "RW": "RW", "ST": "ST",
            "LS": "ST", "RS": "ST", "CF": "ST"}
fifa_added, fifa_upgraded = 0, 0
fifa_clubs_new, fifa_clubs_upd = [], []
GLOB = {}
if os.path.isdir(FIFA_DIR):
    for _fn in sorted(os.listdir(FIFA_DIR)):
        if not _fn.endswith(".json"):
            continue
        fd = json.load(open(os.path.join(FIFA_DIR, _fn)))
        cname = FIFA_CLUB.get(fd["club"])
        if not cname:
            for _dbn in CLUB_IDS:
                if norm(_dbn) == norm(fd["club"]):
                    cname = _dbn
                    break
        if not cname or cname not in CLUB_IDS:
            continue
        cid = CLUB_IDS[cname]
        furl = fd["source"]
        existing = {}
        for _pp in players:
            if _pp["club"]["id"] == cid:
                existing[norm(_pp["full_name"])] = _pp
        for _pp in players:
            GLOB.setdefault(norm(_pp["full_name"]), []).append(_pp)
        had = bool(existing)
        for rec in fd["players"]:
            nm = rec["name"]
            mp = FIFA_POS.get(rec["pos"], "CM")
            ex = existing.get(norm(nm))
            same_club = ex is not None
            if not ex:
                # même joueur listé dans un autre club (transfert ; base FC 27 pas toujours à jour)
                # -> mise à jour de l'existant au lieu d'un doublon
                for _q in GLOB.get(norm(nm), []):
                    if (not isinstance(rec.get("age"), int) or _q.get("age") is None
                            or abs((_q.get("age") or 0) - rec["age"]) <= 1):
                        ex = _q
                        break
            if not ex:
                # collision d'homonymes Wikidata : la date collée par nom seul est contredite
                # par un écart d'âge > 15 ans avec FC 27 -> on fusionne et on réestime l'âge
                for _q in GLOB.get(norm(nm), []):
                    if (_q["id"] in ENR_DOB_IDS and isinstance(rec.get("age"), int)
                            and _q.get("age") is not None and abs(_q["age"] - rec["age"]) > 15):
                        ex = _q
                        ex["dob"] = {"value": None, "status": "UNKNOWN", "source": None, "checked": CONSULTED,
                                     "note": "Date de naissance Wikidata écartée : elle correspondait à un homonyme (écart d'âge incompatible avec FC 27)."}
                        ex["age"] = None
                        break
            if ex:
                ex["evaluation"]["overall"] = {"value": rec["ovr"], "status": "VERIFIED",
                                               "note": "Note globale FC 27 (EA Sports) via FIFA Index.",
                                               "source": furl, "checked": CONSULTED}
                ex["evaluation"]["potential"] = {"value": rec["pot"], "status": "VERIFIED",
                                                 "note": "Potentiel FC 27 (EA Sports) via FIFA Index (échelle 1-99).",
                                                 "source": furl, "checked": CONSULTED}
                if rec.get("wage_eur"):
                    ex["evaluation"]["wage_week_eur"] = {"value": rec["wage_eur"], "status": "VERIFIED",
                                                         "note": "Salaire FC 27 (EA Sports) via FIFA Index.",
                                                         "source": furl, "checked": CONSULTED}
                if rec.get("value_eur"):
                    ex["evaluation"]["market_value_eur"] = {"value": rec["value_eur"], "status": "VERIFIED",
                                                            "note": "Valeur marchande FC 27 (EA Sports) via FIFA Index.",
                                                            "source": furl, "checked": CONSULTED}
                if same_club and rec.get("contract"):
                    contracts.append({"player_id": ex["id"], "player": nm, "club": cname,
                                      "contract_end": str(rec["contract"]), "status": "VERIFIED",
                                      "source": furl, "checked": CONSULTED})
                if ex["nationality"]["status"] != "VERIFIED" and rec.get("nat"):
                    ex["nationality"] = {"value": NAT_EN2FR.get(rec["nat"], rec["nat"]), "status": "VERIFIED",
                                         "note": "FIFA Index (FC 27).", "source": furl, "checked": CONSULTED}
                if ex["dob"]["status"] == "UNKNOWN" and isinstance(rec.get("age"), int):
                    ex["dob"] = {"value": "%d-07-01" % (2026 - rec["age"]), "status": "ESTIMATED",
                                 "confidence": "low",
                                 "note": "Année de naissance déduite de l'âge FC 27 ; jour et mois inconnus.",
                                 "source": furl, "checked": CONSULTED}
                    ex["age"] = rec["age"]
                fifa_upgraded += 1
            else:
                pid_base = "%s-%s" % (cid, slug(nm))
                used_ids[pid_base] = used_ids.get(pid_base, 0) + 1
                npid = pid_base if used_ids[pid_base] == 1 else "%s-%d" % (pid_base, used_ids[pid_base])
                enr2 = ENR_BY_KEY.get(norm(nm))
                # garde anti-homonymes : l'entrée Wikidata doit correspondre à l'âge FC 27
                if (enr2 and enr2.get("dob") and isinstance(rec.get("age"), int)
                        and abs(age(enr2["dob"]) - rec["age"]) > 2):
                    enr2 = None
                aa = rec.get("age")
                if enr2 and enr2.get("dob"):
                    aa = age(enr2["dob"])  # date de naissance vérifiée Wikidata/Wikipedia
                attrs = estimate_attributes(npid, mp, aa)
                # recalage : la moyenne pondérée des attributs suit la note FC 27 vérifiée
                _ov0 = overall_of(attrs, mp)
                _delta = int(round((rec["ovr"] if isinstance(rec.get("ovr"), int) else _ov0) - _ov0))
                if _delta:
                    for _k in attrs:
                        attrs[_k]["value"] = max(30, min(95, attrs[_k]["value"] + _delta))
                np = {
                    "id": npid, "full_name": nm, "display_name": nm,
                    "dob": ({"value": enr2["dob"], "status": "VERIFIED",
                             "source": ("https://www.wikidata.org/wiki/%s" % enr2["qid"]) if enr2.get("qid") else None,
                             "checked": CONSULTED}
                            if (enr2 and enr2.get("dob")) else
                            {"value": "%d-07-01" % (2026 - aa), "status": "ESTIMATED", "confidence": "low",
                             "note": "Année de naissance déduite de l'âge FC 27 ; jour et mois inconnus.",
                             "source": furl, "checked": CONSULTED} if isinstance(aa, int) else U()),
                    "age": aa,
                    "nationality": ({"value": NAT_EN2FR.get(rec["nat"], rec["nat"]), "status": "VERIFIED",
                                     "note": "FIFA Index (FC 27).", "source": furl, "checked": CONSULTED}
                                    if rec.get("nat") else
                                    {"value": NAT_EN2FR.get(enr2["nat"], enr2["nat"]), "status": "VERIFIED",
                                     "source": ("https://www.wikidata.org/wiki/%s" % enr2["qid"]) if enr2.get("qid") else None,
                                     "checked": CONSULTED}
                                    if (enr2 and enr2.get("nat")) else U()),
                    "secondary_nationalities": [],
                    "height_cm": ({"value": enr2["height"], "status": "VERIFIED",
                                   "source": ("https://www.wikidata.org/wiki/%s" % enr2["qid"]) if enr2.get("qid") else None,
                                   "checked": CONSULTED} if (enr2 and enr2.get("height")) else U()),
                    "birthplace": U(),
                    "strong_foot": {"value": ("droit" if (h32(npid + "foot") % 100) < 74 else "gauche"),
                                    "status": "ESTIMATED", "confidence": "low",
                                    "note": "Estimation statistique (environ 74 % de droitiers chez les footballeurs professionnels).",
                                    "source": None, "checked": CONSULTED},
                    "positions": {"main": V(mp), "secondary": V([])},
                    "club": {"current": cname, "owner": None, "id": cid},
                    "shirt_number": (V(rec["num"]) if rec.get("num") else U()),
                    "joined_date": {"value": None, "status": "UNKNOWN", "source": None, "checked": CONSULTED,
                                    "note": "Non publié par la source (FC 27/FIFA Index) ; non inventé."},
                    "previous_club": {"value": None, "status": "UNKNOWN", "source": None, "checked": CONSULTED,
                                      "note": "Non publié par la source (FC 27/FIFA Index) ; non inventé."},
                    "status": "squad", "squad_role": U(), "loan": None,
                    "attributes": attrs,
                    "attributes_note": "ESTIMATIONS pour FOOTBALL MANAGER ULTIMATE, recalées sur la note FC 27 (EA Sports) vérifiée via FIFA Index ; confiance faible.",
                    "evaluation": {
                        "overall": {"value": rec["ovr"], "status": "VERIFIED",
                                    "note": "Note globale FC 27 (EA Sports) via FIFA Index (échelle 1-99).",
                                    "source": furl, "checked": CONSULTED},
                        "potential": {"value": rec["pot"], "status": "VERIFIED",
                                      "note": "Potentiel FC 27 (EA Sports) via FIFA Index (échelle 1-99).",
                                      "source": furl, "checked": CONSULTED},
                        "market_value_eur": ({"value": rec["value_eur"], "status": "VERIFIED",
                                              "note": "Valeur marchande FC 27 (EA Sports) via FIFA Index.",
                                              "source": furl, "checked": CONSULTED} if rec.get("value_eur") else U()),
                        "wage_week_eur": ({"value": rec["wage_eur"], "status": "VERIFIED",
                                           "note": "Salaire FC 27 (EA Sports) via FIFA Index.",
                                           "source": furl, "checked": CONSULTED} if rec.get("wage_eur") else U()),
                        "known_transfer_fee": U(),
                    },
                    "club_career": None,
                    "source": furl, "source_checked": CONSULTED,
                }
                players.append(np)
                GLOB.setdefault(norm(nm), []).append(np)
                if rec.get("contract"):
                    contracts.append({"player_id": npid, "player": nm, "club": cname,
                                      "contract_end": str(rec["contract"]), "status": "VERIFIED",
                                      "source": furl, "checked": CONSULTED})
                fifa_added += 1
        (fifa_clubs_new if not had else fifa_clubs_upd).append(cname)
        for c in CLUBS:
            if c["id"] == cid:
                c["squad_status"] = ("Effectif publié (FC 27 via FIFA Index, %d joueurs : "
                                     "les 23-32 meilleurs de l'effectif ; liste non exhaustive)" % len(fd["players"]))
    # réécriture des clubs avec les statuts d'effectif mis à jour
    w("clubs.json", CLUBS)
    for c in CLUBS:
        w("clubs/%s.json" % c["id"], c)

# corrections ciblées Wikidata/Wikipedia (nationalité résiduelle, et dob/height vérifiées au passage)
_OV_F = os.path.join(os.path.dirname(os.path.abspath(__file__)), "scraped", "nat_overrides.json")
if os.path.exists(_OV_F):
    _OV = json.load(open(_OV_F, encoding="utf-8"))
    for p in players:
        _o = _OV.get(norm(p["full_name"]))
        if not _o:
            continue
        _osrc = _o.get("source") or (("https://www.wikidata.org/wiki/%s" % _o["qid"]) if _o.get("qid") else None)
        if p["nationality"]["status"] == "UNKNOWN" and _o.get("nat"):
            _nnote = "Source consultée directement ; joueur identifié par correspondance de sa date de naissance."
            if _o.get("note"):
                _nnote += " " + _o["note"]
            p["nationality"] = {"value": NAT_EN2FR.get(_o["nat"], _o["nat"]), "status": "VERIFIED",
                                "source": _osrc, "checked": CONSULTED, "note": _nnote}
        if _o.get("dob") and (p["dob"]["status"] != "VERIFIED" or p["dob"].get("value") != _o["dob"]):
            _old = p["dob"].get("value")
            p["dob"] = {"value": _o["dob"], "status": "VERIFIED", "source": _osrc, "checked": CONSULTED,
                        "note": ("Corrigée : les sources discordaient (valeur précédente : %s)." % _old) if _old else None}
            p["age"] = age(_o["dob"])
        if _o.get("height") and p["height_cm"]["status"] == "UNKNOWN":
            p["height_cm"] = {"value": int(_o["height"]), "status": "VERIFIED", "source": _osrc, "checked": CONSULTED}

with_squad_ids = set(p["club"]["id"] for p in players)
w("players.json", players)
for p in players:
    w("players/%s.json" % p["id"], p)
w("contracts.json", contracts)
w("loans.json", LOANS)
w("free_agents.json", FREE_AGENTS)
w("staff.json", STAFF)
w("national_teams.json", {
    "note": "Non recherché dans ces lots (championnats de clubs). Les sélections nationales sont prévues dans un lot ultérieur.",
    "teams": [],
})
w("statistics/season_2026_27_premier_league.json", {
    "competition": "eng-premier-league", "season": SEASON, "as_of": "2026-12-05",
    "top_scorers": [
        {"rank": 1, "player": "Erling Haaland", "club": "Manchester City", "goals": V(11)},
        {"rank": 2, "player": "Dominic Calvert-Lewin", "club": "Leeds United", "goals": V(8)},
        {"rank": 3, "player": "Alexander Isak", "club": "Liverpool", "goals": V(7)},
        {"rank": 4, "player": "Harvey Barnes", "club": "Newcastle United", "goals": V(6)},
    ],
    "clean_sheets": [
        {"rank": 1, "player": "Bart Verbruggen", "club": "Brighton & Hove Albion", "clean_sheets": V(8)},
        {"rank": 2, "player": "David Raya", "club": "Arsenal", "clean_sheets": V(7)},
        {"rank": 3, "player": "Antonín Kinský", "club": "Tottenham Hotspur", "clean_sheets": V(6)},
    ],
    "league_table": "Non intégré dans ce lot (table non étiquetée dans la source) — à compléter.",
    "source": SRC_PL, "checked": CONSULTED,
})

# --- pépites : meilleurs joueurs U21 par potentiel estimé (objectif "stars et pépites")
def _pot_of(p):
    v = p["evaluation"]["potential"]["value"]
    return v if isinstance(v, (int, float)) else 0
u21 = [p for p in players if isinstance(p.get("age"), int) and p["age"] <= 21]
u21.sort(key=lambda p: (-_pot_of(p), p["id"]))
w("statistics/top_young_players.json", {
    "title": "Pépites — joueurs de 21 ans ou moins triés par potentiel",
    "note": ("Classement établi UNIQUEMENT sur les potentiels estimés par le jeu (statut ESTIMATED, confiance faible) "
             "et sur des âges vérifiés (date de naissance ou âge publié par la source). "
             "Ce ne sont jamais des données officielles."),
    "criteria": {"age_max": 21, "sort": "potential (ESTIMATED) décroissant", "limit": 100},
    "count": min(100, len(u21)),
    "players": [
        {"id": p["id"], "name": p["full_name"], "age": p["age"], "club": p["club"]["current"],
         "position": p["positions"]["main"]["value"],
         "overall_estimated": p["evaluation"]["overall"]["value"],
         "potential_estimated": p["evaluation"]["potential"]["value"]}
        for p in u21[:100]
    ],
})
SOURCES = [
    {"id": "wiki-pl-2026-27", "url": SRC_PL, "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
     "data": ["20 clubs, villes, stades, capacités", "managers, capitaines, équipementiers, sponsors", "format de la compétition, fenêtres de transfert", "meilleurs buteurs / clean sheets (au 05/12/2026)"],
     "reliability": "fiable pour les effectifs (modéré par la communauté, sources primaires citées) ; non officiel"},
    {"id": "wiki-ars-2026-27", "url": SRC_ARS, "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
     "data": ["effectif Arsenal : 27 joueurs (numéro, nationalité, poste, date de naissance, taille, pied, contrat, club précédent, frais)", "staff", "transferts, prêts sortants, joueurs libérés"],
     "reliability": "fiable ; non officiel"},
    {"id": "wiki-liv-2026-27", "url": SRC_LIV, "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
     "data": ["effectif Liverpool : 35 joueurs (numéro, poste, date de naissance, club précédent, stats de carrière au club)", "staff", "transferts, prêts entrants/sortants"],
     "reliability": "fiable ; non officiel"},
    {"id": "wiki-hul-2026-27", "url": SRC_HUL, "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
     "data": ["effectif Hull City : 32 joueurs + 7 prêts sortants (numéro, poste, lieu de naissance, date de naissance, club précédent, frais, fin de contrat)", "staff", "transferts, libérés"],
     "reliability": "fiable ; non officiel"},
]
for club_name, sq in SCR["squads"].items():
    mode = sq.get("mode", "squad")
    SOURCES.append({"id": "wiki-" + slug(club_name) + "-2026-27", "url": sq["source"],
                    "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
                    "data": ["effectif %s : %d joueurs (%s)" % (club_name, len(sq["players"]),
                             "effectif publié" if mode == "squad" else "dérivé du tableau d'apparitions, transférés sortants exclus")],
                    "mode": mode, "reliability": "fiable ; non officiel"})
for comp_id, lg in SCR["leagues"].items():
    SOURCES.append({"id": "wiki-" + comp_id + "-2026-27", "url": lg["source"],
                    "publisher": "Wikipedia (EN)", "consulted": CONSULTED,
                    "data": ["clubs participants %s 2026-27 : %d (noms, stades, villes, capacités quand publiés)" % (lg["name"], len(lg["teams"]))],
                    "reliability": "fiable ; non officiel"})
if os.path.isdir(FIFA_DIR) and (fifa_clubs_new or fifa_clubs_upd):
    SOURCES.append({"id": "fifa-index-fc27-2026", "url": "https://fifaindex.com/",
                    "publisher": "FIFA Index (données EA Sports FC 27)", "consulted": CONSULTED,
                    "data": ["effectifs complets publiés pour %d club(s) sans effectif Wikipedia : %s" % (len(fifa_clubs_new), ", ".join(sorted(fifa_clubs_new))) if fifa_clubs_new else "aucun",
                             "notes OVR/POT, valeurs et salaires vérifiés pour %d joueur(s) de %d club(s)" % (fifa_added + fifa_upgraded, len(fifa_clubs_new) + len(fifa_clubs_upd)),
                    "échelle de notes : FC 27 (EA Sports), 1-99 ; différente de DLS (max 86)"],
                    "reliability": "moyenne : reflet de la base EA Sports FC 27, non officiel pour la saison réelle"})
w("sources.json", {"note": "Aucune source fabriquée. Transfermarkt/FBref non utilisés : leurs conditions d'utilisation interdisent la redistribution des données — Wikipedia (CC BY-SA 4.0) a été retenu. Wikidata (CC0) utilisé pour nationalités/dates de naissance/tailles. FIFA Index utilisé pour les effectifs manquants et les notes OVR/POT.", "sources": SOURCES})

# ---------------------------------------------------------------- VALIDATION
dupes, errors, missing = [], [], []

ids = [p["id"] for p in players]
if len(ids) != len(set(ids)): dupes.append("ids joueurs en double")
names_seen = {}
for p in players:
    key = (p["full_name"], p["dob"]["value"])
    names_seen[key] = names_seen.get(key, 0) + 1
for (n, d), c in names_seen.items():
    if c > 1: dupes.append("joueur en double : %s (%s)" % (n, d))
club_ids = set(c["id"] for c in CLUBS)
if len(club_ids) != len(CLUBS): dupes.append("ids clubs en double")
for p in players:
    if p["club"]["id"] not in club_ids: errors.append("club inconnu pour %s" % p["id"])
    if p["dob"]["value"] is None:
        missing.append({"entity": p["id"], "field": "dob"})
    else:
        try: datetime.date.fromisoformat(p["dob"]["value"])
        except Exception: errors.append("date de naissance invalide : %s" % p["id"])
    for k, v in p["attributes"].items():
        if v["value"] is not None and not (30 <= v["value"] <= 95): errors.append("attribut hors bornes : %s/%s" % (p["id"], k))
for lo in LOANS:
    if lo["owner"] not in [c["name"] for c in CLUBS] and lo["owner"] not in ("Barcelona",):
        errors.append("prêt avec club propriétaire inconnu : %s" % lo["player"])
for p in players:
    for grp in ("nationality", "height_cm", "strong_foot", "joined_date", "previous_club"):
        if p[grp]["status"] == "UNKNOWN":
            missing.append({"entity": p["id"], "field": grp})
    if p["status"] == "squad" and p["squad_role"]["status"] == "UNKNOWN":
        pass  # profondeur (titulaire/remplaçant) non publiée : traité plus bas
for c in CLUBS:
    for grp in ("founded", "president", "budget", "squad_value", "website"):
        if c[grp]["status"] == "UNKNOWN":
            missing.append({"entity": c["id"], "field": grp})

# statistiques de statut
def count_status(*roots):
    out = {"VERIFIED": 0, "ESTIMATED": 0, "UNKNOWN": 0}
    def walk(o):
        if isinstance(o, dict):
            if "status" in o and o["status"] in out: out[o["status"]] += 1
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    for r in roots:
        walk(r)
    return out
total_status = count_status(CLUBS, COMPETITIONS, players, contracts, LOANS, FREE_AGENTS, STAFF)

quality = {
    "generated": AS_OF, "lot": "Lots 1-7 — saison 2026-27 : Angleterre (PL + Championship), France (Ligue 1 + Ligue 2), Espagne, Italie, Allemagne (D1) — %d effectifs complets" % len(SCR["squads"]),
    "counts": {
        "countries": len(COUNTRIES), "competitions": len(COMPETITIONS), "clubs": len(CLUBS),
        "clubs_with_squad": len(with_squad_ids), "players": len(players),
        "contracts": len(contracts), "loans": len(LOANS), "free_agents": len(FREE_AGENTS),
        "staff": len(STAFF), "national_teams": 0,
        "players_by_club": {c["name"]: sum(1 for p in players if p["club"]["id"] == c["id"]) for c in CLUBS if sum(1 for p in players if p["club"]["id"] == c["id"])},
    },
    "squads_modes": SCR_MODES,
    "scraped_failures": SCR.get("failures", []),
    "status_counts_all_fields": total_status,
    "notes": [
        "Effectifs issus des tableaux First-team squad des pages saison Wikipedia ; quand la page ne publie pas d'effectif, repli sur le tableau d'apparitions (joueurs transférés sortants exclus) — mode apps_fallback.",
        "Les joueurs prêtés listés dans les tableaux d'effectif source sont rattachés à leur club propriétaire (statut squad), sauf Arsenal/Liverpool/Hull City (traités manuellement avec prêts documentés).",
        "VERIFIED = confirmé par une source listée dans sources.json (consultée le %s)." % CONSULTED,
        "ESTIMATED = estimation clairement identifiée (attributs de jeu, note, potentiel, valeur, salaire) — jamais des données officielles.",
        "UNKNOWN = information indisponible dans les sources ; remplacée par aucune invention.",
    ],
    "controls": {
        "doublons_ids": len(dupes) == 0, "doublons_joueurs": not any(d.startswith("joueur") for d in dupes),
        "clubs_valides": not any("club inconnu" in e for e in errors),
        "dates_naissance_valides": not any("naissance" in e for e in errors),
        "attributs_dans_bornes": not any("bornes" in e for e in errors),
        "erreurs": errors, "doublons": dupes,
    },
}
w("validation/quality_report.json", quality)
w("validation/duplicate_report.json", {"duplicates": dupes, "clean": len(dupes) == 0})
missing.sort(key=lambda m: (m["entity"], m["field"]))
EUROPE = ["Albanie", "Allemagne", "Andorre", "Arménie", "Autriche", "Azerbaïdjan", "Belgique",
          "Biélorussie", "Bosnie-Herzégovine", "Bulgarie", "Chypre", "Croatie", "Danemark",
          "Écosse", "Espagne", "Estonie", "Finlande", "France", "Galles", "Géorgie", "Grèce",
          "Hongrie", "Îles Féroé", "Irlande", "Islande", "Israël", "Italie", "Kazakhstan",
          "Kosovo", "Lettonie", "Liechtenstein", "Lituanie", "Luxembourg", "Macédoine du Nord",
          "Malte", "Moldavie", "Monténégro", "Norvège", "Pays-Bas", "Pologne", "Portugal",
          "Roumanie", "Russie", "Saint-Marin", "Serbie", "Slovaquie", "Slovénie", "Suède",
          "Suisse", "Tchéquie", "Turquie", "Ukraine"]
_covered_fr = set(["Angleterre"] + [c["name"] for c in COUNTRIES if c["id"] != "england"])
not_covered_countries = [{"country": c, "status": "PLANNED"} for c in EUROPE if c not in _covered_fr]
partially_covered = [{"country": c["name"],
                      "covered": c["coverage"]["covered"],
                      "not_covered": c["coverage"]["not_covered"]} for c in COUNTRIES if c["id"] != "england"]
w("validation/missing_data.json", {
    "generated": AS_OF,
    "countries_not_covered": not_covered_countries,
    "england_divisions_not_covered": ["EFL League One (D3)", "effectifs détaillés du Championship (24 clubs vérifiés sans effectif)"],
    "pl_clubs_without_squad": [c["name"] for c in CLUBS if c["competition"] == "eng-premier-league" and c["id"] not in with_squad_ids],
    "clubs_without_squad": [c["name"] for c in CLUBS if c["id"] not in with_squad_ids],
    "squads_derived_from_appearances": [cn for cn, m in SCR_MODES.items() if m == "apps_fallback"],
    "scraped_duplicates_skipped": SKIPPED_DUP,
    "multi_club_players_merged": MULTI_CLUB_DUPES,
    "records_with_club_name_dropped": ("%d lignes de prêt écartées : le nom extrait était un club (artefact de parsing)" % len(_badclub)),
    "partially_covered_countries": partially_covered,
    "known_field_gaps": missing[:400],
    "known_field_gaps_count": len(missing),
    "structural_gaps": [
        "Profondeur de rôle (titulaire/remplaçant/réserve) : non publiée dans les sources — statut UNKNOWN pour tous les joueurs hors prêts.",
        "Nationalité des joueurs de Liverpool et Hull City : non publiée dans les sources récupérées.",
        "Taille et pied fort : vérifiés pour Arsenal uniquement ; UNKNOWN partout ailleurs.",
        "Dates de naissance : UNKNOWN pour les effectifs dérivés des apparitions et le format espagnol (âge seul publié).",
        "Format, règlements, dates des compétitions hors Premier League : UNKNOWN (clubs vérifiés uniquement).",
        "Classement complet de Premier League : table source non étiquetée, non intégrée.",
        "Salaires réels : non publics — uniquement des estimations.",
    ],
})

# ---------------------------------------------------------------- README
n_clubs_sq = len(with_squad_ids)
n_countries = len(COUNTRIES)
n_comps = len(COMPETITIONS)
n_sq_mode_apps = sum(1 for m in SCR_MODES.values() if m == "apps_fallback")
apps_list = ", ".join(sorted(cn for cn, m in SCR_MODES.items() if m == "apps_fallback")) or "aucun"
README = """# FOOTBALL MANAGER ULTIMATE — BASE DE DONNÉES

Base de données footballistique réelle pour FOOTBALL MANAGER ULTIMATE (Godot 4).
**État : mission en cours par lots — LIRE LA COUVERTURE AVANT TOUTE UTILISATION.**

## Couverture réelle (au 2026-12-06)

| Périmètre | Réalisé | Non réalisé |
|---|---|---|
| Pays européens | **%(n_countries)s / ~50** (Angleterre, France, Espagne, Italie, Allemagne) | ~45 pays — voir `validation/missing_data.json` |
| Compétitions | **%(n_comps)s** (Premier League + Championship + Ligue 1 + Ligue 2 + La Liga + Serie A + Bundesliga) | formats et règlements hors PL : UNKNOWN |
| Clubs | **%(n_clubs)s** (identités vérifiées, stades/capacités quand publiés) | D2/D3 de la plupart des pays |
| Clubs avec effectif | **%(n_clubs_sq)s / %(n_clubs)s** | %(n_clubs_no_sq)s clubs sans effectif (liste dans `validation/missing_data.json`) |
| Joueurs | **%(n_players)s** (identités vérifiées depuis les pages saison 2026-27) | ~70 000 joueurs visés par la mission |
| Contrats | **%(n_contracts)s** (fins de contrat vérifiées quand publiées) | — |
| Prêts | **24** prêts documentés en détail (Arsenal/Liverpool/Hull) | prêts des autres clubs : inclus dans les effectifs, non détaillés |
| Agents libres | **8** (confirmés sans club au 06/12/2026) | — |
| Staff | **16** membres (3 clubs) | staff des autres clubs |
| Sélections nationales | 0 | prévu dans un lot ultérieur |

Effectifs (mode) : %(n_mode_squad)s effectifs publiés, %(n_mode_apps)s dérivés du tableau d'apparitions
(joueurs transférés sortants exclus — %(apps_list)s).

## Statuts des informations (compte réel : %(s_verified)s VERIFIED / %(s_estimated)s ESTIMATED / %(s_unknown)s UNKNOWN)

- **VERIFIED** : confirmée par une source de `sources.json` (consultée le 2026-12-06).
- **ESTIMATED** : estimation clairement identifiée (attributs de jeu, note générale, potentiel, valeur marchande, salaire). **Ce ne sont jamais des statistiques officielles** — profil par poste, modulé par l'âge, tirage déterministe par identifiant, confiance `low`.
- **UNKNOWN** : information indisponible dans les sources — **aucune invention** ne la remplace (taille, pied fort, dates de naissance des formats sans DOB, règlements hors PL...).

## Sources et licences

Sources : Wikipedia (pages saison 2026-27, détail dans `sources.json`, URL + date de consultation + périmètre).
**Transfermarkt/FBref volontairement non utilisés** : leurs conditions d'utilisation interdisent la redistribution des données. Les faits proviennent de Wikipedia (CC BY-SA 4.0 — attribution requise en cas de redistribution) et sont des données factuelles (noms, dates, postes, montants). Aucune source n'est fabriquée.

## Arborescence

```
countries.json / competitions.json / clubs.json / players.json
contracts.json / loans.json / free_agents.json / staff.json
national_teams.json / sources.json
countries/  competitions/  clubs/  players/   (1 fichier par entité)
statistics/                                  (stats de saison vérifiées)
validation/  quality_report.json · missing_data.json · duplicate_report.json
```

## Archive

L'archive `FOOTBALL_MANAGER_ULTIMATE_DATABASE.zip` est un instantané de la base au 2026-12-06. Régénérer avec `python3 db_build/scrape_wiki.py` puis `python3 db_build/build_db.py`.

Les identifiants sont stables et uniques (`eng-arsenal`, `es-real-madrid-cf`, `eng-arsenal-david-raya`…). Les fiches joueurs référencent leur club par identifiant, sans recopier les données du club.

## Import dans FOOTBALL MANAGER ULTIMATE (Godot 4)

Le jeu lit déjà du JSON. Pour fusionner cette base réelle avec le monde du jeu : charger `clubs.json` et `players.json` avec `FileAccess` + `JSON.parse_string`, mapper `club.id` → `Club` et `player.id` → `Player` du jeu (`src/data/club.gd`, `src/data/player.gd`). Les champs `ESTIMATED` alimentent directement les attributs du jeu ; les champs `UNKNOWN` doivent rester à leurs valeurs par défaut du générateur. Un adaptateur dédié est prévu lors de l'extension de la base.

## Méthode et prochains lots

Méthode (§8 de la mission) : par pays et division → identification des clubs → vérification de participation → effectifs → sources → contrôles qualité → export → relecture. Les lots suivants conserveront les mêmes identifiants et formats.

Faits (lots 1 à 7) : Angleterre — 20 clubs de PL identifiés (effectifs complets pour 17, dont Arsenal/Liverpool/Hull traités manuellement avec détails) et 24 clubs de Championship vérifiés ; France — Ligue 1 (18 clubs) et Ligue 2 (18 clubs) vérifiées (effectifs pour les clubs dont la page source publie un effectif ; le National D3 n'existe pas dans les sources consultées) ; Espagne, Italie, Allemagne — D1 complètes (20+20+18 clubs vérifiés) avec effectifs complets pour les clubs publiés (Real Madrid, Barcelona, Atlético, Sevilla, Valencia, Villarreal, Real Sociedad, Betis, Athletic, Roma, Juventus, Inter, Milan, Napoli, Lazio, Bayern, Dortmund, Leverkusen, Stuttgart, Leipzig et autres). Un fichier `statistics/top_young_players.json` classe les pépites (U21) par potentiel estimé.

Manquants déclarés : effectifs des clubs dont la page source ne publie aucun tableau (aucune invention pour les combler), Championnat National (D3 française, page absente des sources), League One, 45 autres pays, sélections nationales. **Aucun pays ne sera déclaré terminé tant que ses clubs et effectifs manquent.**

Prochains lots proposés : (1) effectifs manquants des D1 via d'autres pages sources ; (2) effectifs du Championship ; (3) sélections nationales majeures.

## Régénérer / valider

```bash
python3 db_build/scrape_wiki.py   # (re)télécharge et analyse les pages sources (cache local)
python3 db_build/build_db.py      # régénère toute l'arborescence depuis les données sourcées
```
Les rapports de validation sont régénérés à chaque exécution (`validation/`).
""" % {
    "n_countries": n_countries, "n_comps": n_comps, "n_clubs": len(CLUBS),
    "n_clubs_sq": n_clubs_sq, "n_clubs_no_sq": len(CLUBS) - n_clubs_sq,
    "n_players": len(players), "n_contracts": len(contracts),
    "n_mode_squad": sum(1 for m in SCR_MODES.values() if m != "apps_fallback"),
    "n_mode_apps": n_sq_mode_apps,
    "apps_list": apps_list,
    "s_verified": total_status["VERIFIED"], "s_estimated": total_status["ESTIMATED"],
    "s_unknown": total_status["UNKNOWN"],
}
with open(os.path.join(OUT, "README.md"), "w", encoding="utf-8") as f:
    f.write(README)

print("Clubs:", len(CLUBS), "| Joueurs:", len(players), "| Contrats:", len(contracts),
      "| Prêts:", len(LOANS), "| Agents libres:", len(FREE_AGENTS), "| Staff:", len(STAFF))
print("Statuts (tous champs):", total_status)
print("Erreurs:", errors if errors else "aucune", "| Doublons:", dupes if dupes else "aucun")
print("Champs manquants tracés:", len(missing))
