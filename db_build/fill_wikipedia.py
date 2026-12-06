# Complète taille / dob / nationalité restantes depuis l'infobox Wikipedia (EN) du joueur.
# Entrée : db_build/scraped/wikidata_players.json (fill_wikidata.py) — enrichi en place.
import json, os, re, time, html as htm, urllib.request, urllib.parse

BASE = os.path.dirname(os.path.abspath(__file__))
WD = os.path.join(BASE, "scraped", "wikidata_players.json")
CACHE = os.path.join(BASE, "cache_players")
os.makedirs(CACHE, exist_ok=True)
UA = {"User-Agent": "Mozilla/5.0 (football-database-research)"}

def strip(s):
    s = re.sub(r"<style[^>]*>.*?</style>", "", s, flags=re.S)
    s = re.sub(r"<[^>]+>", "", s)
    s = htm.unescape(s)
    return re.sub(r"\s+", " ", s).strip()

def fetch(title):
    fn = os.path.join(CACHE, re.sub(r"[^\w-]", "_", title) + ".html")
    if os.path.exists(fn) and os.path.getsize(fn) > 5000:
        return open(fn, encoding="utf-8").read()
    url = "https://en.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_"), safe="()%_'&-.,")
    req = urllib.request.Request(url, headers=UA)
    for attempt in range(3):
        try:
            d = urllib.request.urlopen(req, timeout=40).read().decode("utf-8", "replace")
            open(fn, "w", encoding="utf-8").write(d)
            time.sleep(0.15)
            return d
        except Exception as e:
            if "404" in str(e):
                open(fn, "w").write("")
                return ""
            time.sleep(2)
    return ""

def infobox(page):
    i = page.find('class="infobox')
    if i == -1: return None
    j = page.find("</table>", i)
    return page[i:j if j != -1 else i + 20000]

def row_value(ib, label_re):
    m = re.search(r'<th[^>]*scope="row"[^>]*>\s*<span[^>]*>%s</span>.*?</th>\s*<td[^>]*>(.*?)</td>' % label_re, ib, flags=re.S | re.I)
    if not m:
        m = re.search(r'<th[^>]*scope="row"[^>]*>\s*%s.*?</th>\s*<td[^>]*>(.*?)</td>' % label_re, ib, flags=re.S | re.I)
    return m.group(1) if m else None

def parse_height(v):
    if not v: return None
    t = strip(v)
    m = re.search(r'(\d)\s*m\s*(\d{1,2})\s*cm', t) or re.search(r'(\d)\.(\d{2})\s*m', t)
    if m: return int(m.group(1)) * 100 + int(m.group(2))
    m = re.search(r'(\d{2,3})\s*cm', t)
    if m: return int(m.group(1))
    m = re.search(r'(\d+)\s*(?:ft|&#160;|ft\.?)\s*(\d{1,2})\s*(?:in)?', t)
    if m: return round(int(m.group(1)) * 30.48 + int(m.group(2)) * 2.54)
    return None

def parse_dob(v):
    if not v: return None
    m = re.search(r'class="bday">(\d{4}-\d{2}-\d{2})<', v)
    if m: return m.group(1)
    m = re.search(r'(\d{4}-\d{2}-\d{2})', v)
    return m.group(1) if m else None

data = json.load(open(WD, encoding="utf-8"))
todo = [n for n, v in data.items() if not v["height"] or not v["dob"] or not v["nat"]]
print("pages joueur à consulter :", len(todo))
import unicodedata
def norm(s):
    return re.sub(r"[^a-z0-9]", "", unicodedata.normalize("NFD", s).encode("ascii", "ignore").decode().lower())

got_h = got_d = got_n = 0
for n in todo:
    v = data[n]
    page = fetch(n)
    if not page: continue
    ib = infobox(page)
    if not ib: continue
    if not v["height"]:
        h = parse_height(row_value(ib, "Height"))
        if h and 150 <= h <= 210: v["height"], got_h = h, got_h + 1
    if not v["dob"]:
        d = parse_dob(row_value(ib, r"Date of birth"))
        if d: v["dob"], got_d = d, got_d + 1
    if not v["nat"]:
        # le titre de page "X (footballer, born 2000)" etc. ne donne pas la nationalité ;
        # on tente la ligne "National team" de l'infobox "infobox football biography" (vieux format)
        nt = row_value(ib, r"National team")
        if nt and strip(nt) and "team" not in strip(nt).lower():
            v["nat"], got_n = strip(nt), got_n + 1
json.dump(data, open(WD, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("Wikipedia -> taille:", got_h, "| dob:", got_d, "| nat:", got_n)
rest = sum(1 for v in data.values() if not v["height"])
print("joueurs restant sans taille :", rest)
