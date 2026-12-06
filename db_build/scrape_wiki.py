# Scraper Wikipedia -> db_build/scraped/scraped_data.json
# Sources : pages saison 2026-27 de Wikipedia (EN). Cache HTML dans db_build/cache/.
import json, os, re, html, time, urllib.request, urllib.parse

BASE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(BASE, "cache")
OUT = os.path.join(BASE, "scraped")
os.makedirs(CACHE, exist_ok=True)
os.makedirs(OUT, exist_ok=True)
CONSULTED = "2026-12-06"
UA = {"User-Agent": "Mozilla/5.0 (football-database-research)"}

PL_SQUADS = {
    "Aston Villa": "2026–27 Aston Villa F.C. season",
    "Bournemouth": ["2026–27 A.F.C. Bournemouth season", "2026–27 AFC Bournemouth season", "2026–27 Bournemouth season"],
    "Brentford": "2026–27 Brentford F.C. season",
    "Brighton & Hove Albion": "2026–27 Brighton & Hove Albion F.C. season",
    "Chelsea": "2026–27 Chelsea F.C. season",
    "Coventry City": "2026–27 Coventry City F.C. season",
    "Crystal Palace": "2026–27 Crystal Palace F.C. season",
    "Everton": "2026–27 Everton F.C. season",
    "Fulham": "2026–27 Fulham F.C. season",
    "Ipswich Town": "2026–27 Ipswich Town F.C. season",
    "Leeds United": "2026–27 Leeds United F.C. season",
    "Manchester City": "2026–27 Manchester City F.C. season",
    "Manchester United": "2026–27 Manchester United F.C. season",
    "Newcastle United": "2026–27 Newcastle United F.C. season",
    "Nottingham Forest": "2026–27 Nottingham Forest F.C. season",
    "Sunderland": "2026–27 Sunderland A.F.C. season",
    "Tottenham Hotspur": "2026–27 Tottenham Hotspur F.C. season",
}
EU_SQUADS = {
    "Real Madrid": "2026–27 Real Madrid CF season",
    "Barcelona": "2026–27 FC Barcelona season",
    "Atlético Madrid": "2026–27 Atlético Madrid season",
    "Bayern Munich": "2026–27 FC Bayern Munich season",
    "Bayer Leverkusen": "2026–27 Bayer 04 Leverkusen season",
    "Borussia Dortmund": "2026–27 Borussia Dortmund season",
    "Paris Saint-Germain": ["2026–27 Paris Saint-Germain F.C. season", "2026–27 Paris Saint-Germain FC season", "2026–27 PSG season"],
    "Marseille": "2026–27 Olympique de Marseille season",
    "Monaco": "2026–27 AS Monaco FC season",
    "Inter Milan": "2026–27 Inter Milan season",
    "Juventus": "2026–27 Juventus FC season",
    "AC Milan": "2026–27 AC Milan season",
    "Napoli": ["2026–27 SSC Napoli season", "2026–27 Napoli SSC season", "2026–27 S.S.C. Napoli season"],
}
LEAGUES = {
    "eng-efl-championship": ("Championship", "Angleterre", "england", 2, "2026–27 EFL Championship"),
    "fr-ligue-1": ("Ligue 1", "France", "france", 1, "2026–27 Ligue 1"),
    "es-la-liga": ("La Liga", "Espagne", "spain", 1, "2026–27 La Liga"),
    "it-serie-a": ("Serie A", "Italie", "italy", 1, "2026–27 Serie A"),
    "de-bundesliga": ("Bundesliga", "Allemagne", "germany", 1, "2026–27 Bundesliga"),
}

def fetch(title):
    fn = os.path.join(CACHE, re.sub(r"[^\w-]", "_", title) + ".html")
    if os.path.exists(fn) and os.path.getsize(fn) > 10000:
        return open(fn, encoding="utf-8").read()
    url = "https://en.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_"), safe="()%_'&")
    req = urllib.request.Request(url, headers=UA)
    last = None
    for attempt in range(3):
        try:
            data = urllib.request.urlopen(req, timeout=40).read().decode("utf-8", "replace")
            open(fn, "w", encoding="utf-8").write(data)
            time.sleep(0.5)
            return data
        except Exception as e:
            last = e
            time.sleep(1.5)
    raise last

def strip(s):
    s = re.sub(r"<sup[^>]*>.*?</sup>", "", s, flags=re.S)
    s = re.sub(r"<[^>]+>", "", s)
    s = html.unescape(s)
    return re.sub(r"\s+", " ", s).strip()

def cell_text(c):
    return strip(c)

def cell_flag(c):
    m = re.search(r'(?:flagicon|fbaicon|fbicon|flagdeco|flag)[^{}]*?"1":\{"wt":"([A-Z]{2,4})"', c)
    if m: return m.group(1)
    m = re.search(r'class="flagicon".*?<a[^>]*>\s*([A-Z]{2,4})\s*</a>', c, flags=re.S)
    if m: return m.group(1)
    m = re.search(r'title="([A-Z][a-z]+)"[^>]*><img[^>]*Flag_of', c)
    if m:
        return {"England": "ENG", "France": "FRA", "Italy": "ITA", "Spain": "ESP",
                "Germany": "GER"}.get(m.group(1))
    return None

def cell_bday(c):
    m = re.search(r'class="bday">(\d{4}-\d{2}-\d{2})</span>', c)
    if m: return m.group(1)
    m = re.search(r'data-sort-value="(\d{4}-\d{2}-\d{2})"', c)
    if m: return m.group(1)
    m = re.search(r"(\d{1,2}\s+\w+\s+\d{4})\s*</span>", c)
    return None

def cell_link(c):
    m = re.search(r"<a[^>]*>(.*?)</a>", c, flags=re.S)
    if m:
        txt = strip(m.group(1))
        if txt: return txt
    m = re.search(r'<a[^>]*title="([^"]+)"[^>]*>', c)
    return m.group(1) if m else None

def tables_after(page, heading_ids):
    for hid in heading_ids:
        i = page.find('id="%s"' % hid)
        if i == -1: continue
        seg = page[i:]
        j = seg.find("<h2", 10)
        if j != -1: seg = seg[:j]
        return seg
    return None

def parse_squad(page, url):
    seg = tables_after(page, ["First-team_squad", "First_team_squad", "Squad_information",
                              "Current_squad", "Squad", "Players", "First_team"])
    if not seg:
        return None
    BAD = ("date", "from", "to", "fee", "total", "rank", "against", "award",
           "minutes", "apps", "score", "result", "ref", "transferred", "type")
    rows_out, seen = [], set()
    for tbl in re.findall(r"<table[^>]*>.*?</table>", seg, flags=re.S):
        rows = re.findall(r"<tr[^>]*>(.*?)</tr>", tbl, flags=re.S)
        if not rows: continue
        heads = [cell_text(h).lower() for h in re.findall(r"<th[^>]*>(.*?)</th>", rows[0], flags=re.S)]
        if not any("player" in h for h in heads): continue
        def col(*names):
            for n in names:
                for i, h in enumerate(heads):
                    if n in h: return i
            return None
        c_num, c_play, c_pos = col("no", "shirt", "n"), col("player", "name"), col("position", "pos")
        c_nat = col("nationality", "nation", "nat")
        c_dob = col("date of birth", "birth")
        c_age = col("age")
        allowed = {"no.", "no", "n", "pos.", "pos", "nation", "nat.", "nat", "player",
                   "position", "positions", "shirt no.", "#", "name", "age", "eu",
                   "since", "app", "apps", "goals", "ends", "contract ends"}
        if c_dob is None and c_age is None:
            if not all(h.strip() in allowed for h in heads if h.strip()):
                continue
        c_frm = col("signed from", "moved from", "previous club", "from")
        c_jd = col("date signed", "signed date", "signed in", "joined", "since")
        c_fee = col("fee", "transfer")
        c_end = col("contract end", "ends", "contract")
        for row in rows[1:]:
            cells = re.findall(r"<t([dh])[^>]*>(.*?)</t\1>", row, flags=re.S)
            tds = [c for (t, c) in cells if t == "d"]
            if len(tds) < 2: continue
            def g(ci):
                return tds[ci] if ci is not None and ci < len(tds) else None
            play = g(c_play if c_play is not None else 1)
            name = cell_link(play) or cell_text(play)
            if not name: continue
            name = re.sub(r"\s*\((?:footballer|soccer)[^)]*\)\s*$", "", name)
            name = re.sub(r"\((?:C|VC|captain|vice-captain|3rd captain|co-captain)\)", "", name).strip()
            if name.lower() in seen: continue
            seen.add(name.lower())
            txt = cell_text(play)
            role = "captain" if re.search(r"\(C\)", txt) else ("vice-captain" if re.search(r"\(VC\)", txt) else None)
            rec = {"name": name, "role": role,
                   "pos": cell_text(g(c_pos)) if c_pos is not None else None,
                   "nat": cell_flag(g(c_nat)) if c_nat is not None else None,
                   "dob": cell_bday(g(c_dob)) if c_dob is not None else None,
                   "age": cell_text(g(c_age)) if c_age is not None else None,
                   "num": cell_text(g(c_num)) if c_num is not None else None,
                   "frm": cell_text(g(c_frm)) if c_frm is not None else None,
                   "joined": cell_text(g(c_jd)) if c_jd is not None else None,
                   "fee": cell_text(g(c_fee)) if c_fee is not None else None,
                   "cend": cell_text(g(c_end)) if c_end is not None else None}
            rows_out.append(rec)
    return rows_out or None

def parse_apps(page):
    for tbl in re.findall(r"<table[^>]*>.*?</table>", page, flags=re.S):
        rows = re.findall(r"<tr[^>]*>(.*?)</tr>", tbl, flags=re.S)
        if not rows: continue
        heads = [cell_text(h).lower() for h in re.findall(r"<th[^>]*>(.*?)</th>", rows[0], flags=re.S)]
        if not any("player" in h for h in heads): continue
        if not any("total" in h for h in heads): continue
        if not any("pos" in h for h in heads): continue
        if not any(("nat" in h) for h in heads): continue
        def col(*names):
            for n in names:
                for i, h in enumerate(heads):
                    if n in h: return i
            return None
        c_num, c_play, c_pos = col("no", "n"), col("player"), col("position", "pos")
        c_nat = col("nationality", "nation", "nat")
        out = []
        for row in rows[1:]:
            cells = re.findall(r"<t([dh])[^>]*>(.*?)</t\1>", row, flags=re.S)
            tds = [c for (t, c) in cells if t == "d"]
            if len(tds) < 4: continue
            def g(ci):
                return tds[ci] if ci is not None and ci < len(tds) else None
            name = cell_link(g(c_play)) or cell_text(g(c_play))
            if not name: continue
            out.append({"name": name, "role": None,
                        "pos": cell_text(g(c_pos)) if c_pos is not None else None,
                        "nat": cell_flag(g(c_nat)) if c_nat is not None else None,
                        "dob": None, "age": None,
                        "num": cell_text(g(c_num)) if c_num is not None else None,
                        "frm": None, "joined": None, "fee": None, "cend": None})
        if len(out) >= 15:
            return out
    return None

def transfers_out_names(page):
    names = set()
    for tbl in re.findall(r"<table[^>]*>.*?</table>", page, flags=re.S):
        rows = re.findall(r"<tr[^>]*>(.*?)</tr>", tbl, flags=re.S)
        if not rows: continue
        heads = [cell_text(h).lower() for h in re.findall(r"<th[^>]*>(.*?)</th>", rows[0], flags=re.S)]
        if not any("player" in h for h in heads): continue
        if not any(h.strip() == "to" for h in heads): continue
        ci = [i for i, h in enumerate(heads) if h.strip() == "to"][0]
        for row in rows[1:]:
            cells = re.findall(r"<t([dh])[^>]*>(.*?)</t\1>", row, flags=re.S)
            tds = [c for (t, c) in cells if t == "d"]
            if ci < len(tds):
                nm = cell_link(tds[ci]) or cell_text(tds[ci])
                if nm: names.add(nm.lower())
    return names

def parse_league_teams(page):
    for tbl in re.findall(r"<table[^>]*>.*?</table>", page, flags=re.S):
        rows = re.findall(r"<tr[^>]*>(.*?)</tr>", tbl, flags=re.S)
        if not rows: continue
        heads = [cell_text(h).lower() for h in re.findall(r"<th[^>]*>(.*?)</th>", rows[0], flags=re.S)]
        if not any(("team" in h or "club" in h) for h in heads): continue
        if not any(("stadium" in h or "location" in h) for h in heads): continue
        def col(*names):
            for n in names:
                for i, h in enumerate(heads):
                    if n in h: return i
            return None
        c_team, c_stad, c_loc, c_cap = col("team", "club"), col("stadium"), col("location"), col("capacity")
        if c_team is None: continue
        teams = []
        for row in rows[1:]:
            cells = re.findall(r"<t([dh])[^>]*>(.*?)</t\1>", row, flags=re.S)
            tds = [c for (t, c) in cells if t == "d"]
            if len(tds) < 2: continue
            def g(ci):
                return tds[ci] if ci is not None and ci < len(tds) else None
            name = cell_link(g(c_team)) or cell_text(g(c_team))
            if not name: continue
            cap = cell_text(g(c_cap)) if c_cap is not None else None
            cap = re.sub(r"[^\d]", "", cap) if cap else None
            teams.append({"name": name, "stadium": cell_text(g(c_stad)) if c_stad is not None else None,
                          "location": cell_text(g(c_loc)) if c_loc is not None else None,
                          "capacity": int(cap) if cap else None})
        if len(teams) >= 10:
            return teams
    return None

result = {"squads": {}, "leagues": {}, "failures": []}

todo = {}
for club, title in PL_SQUADS.items():
    todo[club] = [title]
for club, title in EU_SQUADS.items():
    todo[club] = title if isinstance(title, list) else [title]
for club, titles in todo.items():
    got = None
    for t in titles:
        try:
            page = fetch(t)
            players = parse_squad(page, t)
            if players and len(players) >= 10:
                got = {"source": "https://en.wikipedia.org/wiki/" + t.replace(" ", "_"),
                       "title": t, "mode": "squad", "players": players}
                break
            apps = parse_apps(page)
            if apps and len(apps) >= 15:
                excl = transfers_out_names(page)
                apps = [a for a in apps if a["name"].lower() not in excl]
                if len(apps) >= 15:
                    got = {"source": "https://en.wikipedia.org/wiki/" + t.replace(" ", "_"),
                           "title": t, "mode": "apps_fallback", "players": apps}
                    break
        except Exception as e:
            result["failures"].append({"club": club, "title": t, "error": str(e)[:120]})
    if got:
        result["squads"][club] = got
        print("OK  %-22s %2d joueurs" % (club, len(got["players"])))
    else:
        print("ECHEC", club)

for comp_id, (comp_name, country_fr, country_en, level, title) in LEAGUES.items():
    try:
        page = fetch(title)
        teams = parse_league_teams(page)
        if teams:
            result["leagues"][comp_id] = {
                "name": comp_name, "country_fr": country_fr, "country_en": country_en,
                "level": level, "source": "https://en.wikipedia.org/wiki/" + title.replace(" ", "_"),
                "teams": teams}
            print("OK  ligue %-18s %2d clubs" % (comp_name, len(teams)))
        else:
            result["failures"].append({"club": comp_id, "title": title, "error": "table des clubs introuvable"})
            print("ECHEC ligue", comp_name)
    except Exception as e:
        result["failures"].append({"club": comp_id, "title": title, "error": str(e)[:120]})
        print("ECHEC ligue", comp_name, e)

with open(os.path.join(OUT, "scraped_data.json"), "w", encoding="utf-8") as f:
    json.dump(result, f, ensure_ascii=False, indent=1)
n_pl = sum(len(v["players"]) for k, v in result["squads"].items() if k in PL_SQUADS)
print("Total: %d clubs avec effectif (%d joueurs PL), %d ligues, %d echecs" %
      (len(result["squads"]), n_pl, len(result["leagues"]), len(result["failures"])))
