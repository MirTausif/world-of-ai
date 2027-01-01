"""Builds assets/data/*.json from the raw collected data.
Usage: python3 tools/build_data.py <folder containing claude-data/> """
import json, re, sys
from pathlib import Path

if "--force" not in sys.argv:
    sys.exit("STOP: raw data is older than assets/data. Running this loses history.")
RAW = Path(sys.argv[1]) / "claude-data"
OUT = Path(__file__).resolve().parent.parent / "assets" / "data"
OFFICIAL = {"openai.com", "anthropic.com", "blog.google", "deepmind.google",
            "ai.meta.com", "about.fb.com", "microsoft.com", "aboutamazon.com",
            "aws.amazon.com", "mistral.ai", "x.ai", "deepseek.com", "stability.ai",
            "cohere.com", "huggingface.co", "nvidia.com", "apple.com", "amd.com",
            "arxiv.org", "github.com", "midjourney.com", "alibabacloud.com",
            "qwenlm.github.io", "research.google", "amazon.science"}

def load(name):
    return json.loads((RAW / name).read_text(encoding="utf-8"))

def save(name, rows):
    (OUT / name).write_text(json.dumps(rows, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(name, len(rows))

def known(v):
    return None if v in ("unknown", "", None) else v

def fact(f):
    return {"v": known(f["value"]), "est": f.get("status") != "confirmed"}

def official(url):
    host = re.sub(r"^https?://(www\.)?", "", url).split("/")[0]
    return any(host == d or host.endswith("." + d) for d in OFFICIAL)

save("countries.json", [{
    "iso3": "KOS" if c["country"] == "Kosovo" else c["iso3"],
    "name": c["country"],
    "tier": c["playable_tier"],
    "population": fact(c["population"]),
    "gdpPerCapita": fact(c["gdp_per_capita_usd"]),
    "internetPercent": fact(c["internet_users_percent"]),
    "scores": c["game_scores_derived"],
} for c in load("countries-2022.json")])

save("companies.json", [{
    "name": r["company"],
    "asOf": r["as_of_date"],
    "employees": fact(r["employees"]),
    "valuationUsd": fact(r["valuation_usd"]),
    "revenueUsd": fact(r["revenue_usd_annual"]),
    "fundingUsd": fact(r["total_funding_usd"]),
    "products": r["existing_products"]["value"],
} for r in load("companies-2022.json")])

models = [{
    "name": m["name"], "company": m["company"], "date": m["date"], "type": m["type"],
    "access": m["open_or_closed"], "officialSource": official(m["source_url"]),
    "source": m["source_url"],
} for m in load("model-releases.json") if re.fullmatch(r"\d{4}-\d\d-\d\d", m["date"])]
save("models.json", sorted(models, key=lambda m: m["date"]))

events = [{
    "id": e["id"], "title": e["title"], "category": e["category"],
    "countries": e["countries"], "date": e["start_date"], "severity": e["severity"],
    "description": e["description"], "sources": e["sources"],
} for y in range(2022, 2027) for e in load(f"events-{y}.json")]
bad = [e["id"] for e in events if not re.fullmatch(r"\d{4}-\d\d-\d\d", e["date"])]
print("events without exact date (skipped):", len(bad))
save("events.json", sorted([e for e in events if e["id"] not in bad], key=lambda e: e["date"]))
