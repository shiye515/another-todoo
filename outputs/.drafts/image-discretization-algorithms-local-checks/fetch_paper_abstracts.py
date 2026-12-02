#!/usr/bin/env python3
"""Fetch bibliographic metadata + abstracts for key papers from public scholarly APIs.

Fallback order per paper: OpenAlex -> Semantic Scholar -> Crossref. Only stdlib.
Usage: python3 -I fetch_paper_abstracts.py > log
"""
import json
import sys
import time
import urllib.parse
import urllib.request

UA = "image-discretization-research/1.0 (literature metadata check)"

# (label, doi or None, title query)
PAPERS = [
    ("Ostromoukhov 2001, error diffusion with variable coefficients", "10.1145/383259.383326",
     "A simple and efficient error diffusion algorithm"),
    ("Chang, Alain, Ostromoukhov 2009, structure-aware error diffusion", "10.1145/1618452.1618508",
     "Structure-aware error diffusion"),
    ("Heckbert, color image quantization for frame buffer display", "10.1145/800250.807292",
     "Color image quantization for frame buffer display"),
    ("Ulichney 1993, void-and-cluster", "10.1117/12.152707",
     "The void-and-cluster method for dither array generation"),
    ("Oztireli & Gross 2015, perceptually based image downscaling", None,
     "Perceptually based image downscaling"),
    ("Weber et al. 2016, detail-preserving image downscaling", None,
     "Rapid, detail-preserving image downscaling"),
    ("Germer et al., pixelated image abstraction", None,
     "Pixelated image abstraction"),
    ("Han et al. 2018, deep unsupervised pixelization", None,
     "Deep unsupervised pixelization"),
    ("Shih et al. 2019, pixelization and crystallization", None,
     "Pixelization and crystallization of images and videos"),
    ("Knuth 1987, digital halftones by dot diffusion", None,
     "Digital halftones by dot diffusion"),
    ("Mitsa & Parker 1992, blue-noise mask", None,
     "Digital halftoning technique using a blue-noise mask"),
    ("Zhou & Fang 2003, green-noise error diffusion", None,
     "Green-noise digital halftoning with dither array"),
]


def get(url, timeout=25):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8", "replace")


def from_inverted(inv):
    if not inv:
        return None
    pos = {}
    for word, idxs in inv.items():
        for i in idxs:
            pos[i] = word
    return " ".join(pos[i] for i in sorted(pos))


def openalex(doi, title):
    base = "https://api.openalex.org/works/"
    url = base + "doi:" + doi if doi else base + "?search=%s&per-page=3" % urllib.parse.quote(title)
    try:
        data = json.loads(get(url))
    except Exception as exc:
        return None, "openalex error: %s" % exc
    items = [data] if doi else data.get("results", [])
    for item in items:
        if not item:
            continue
        if not doi and title.lower()[:20] not in (item.get("title") or "").lower():
            continue
        return {
            "api": "OpenAlex",
            "url": item.get("id") or url,
            "title": item.get("title"),
            "year": item.get("publication_year"),
            "doi": item.get("doi"),
            "venue": ((item.get("primary_location") or {}).get("source") or {}).get("display_name"),
            "authors": [a["author"]["display_name"] for a in item.get("authorships", [])],
            "abstract": from_inverted(item.get("abstract_inverted_index")),
        }, None
    return None, "openalex: no matching result"


def semantic(doi, title):
    base = "https://api.semanticscholar.org/graph/v1/paper/"
    url = (base + "DOI:" + doi) if doi else (base + "search?limit=3&query=" + urllib.parse.quote(title))
    url += "&fields=title,year,venue,authors,abstract,externalIds" if url.endswith(str(doi)) or doi else "&fields=title,year,venue,authors,abstract,externalIds"
    try:
        data = json.loads(get(url))
    except Exception as exc:
        return None, "semantic scholar error: %s" % exc
    items = [data] if doi else data.get("data", [])
    for item in items:
        if not item:
            continue
        if not doi and title.lower()[:20] not in (item.get("title") or "").lower():
            continue
        return {
            "api": "Semantic Scholar",
            "url": "https://www.semanticscholar.org/paper/%s" % item.get("paperId"),
            "title": item.get("title"),
            "year": item.get("year"),
            "doi": (item.get("externalIds") or {}).get("DOI"),
            "venue": item.get("venue"),
            "authors": [a["name"] for a in item.get("authors", [])],
            "abstract": item.get("abstract"),
        }, None
    return None, "semantic scholar: no matching result"


def crossref(doi, title):
    base = "https://api.crossref.org/works/"
    url = base + urllib.parse.quote(doi) if doi else (base + "?rows=3&query.bibliographic=" + urllib.parse.quote(title))
    try:
        data = json.loads(get(url))
    except Exception as exc:
        return None, "crossref error: %s" % exc
    items = [data["message"]] if doi else data["message"].get("items", [])
    for item in items:
        if not item:
            continue
        t = " ".join(item.get("title") or [])
        if not doi and title.lower()[:20] not in t.lower():
            continue
        return {
            "api": "Crossref",
            "url": "https://doi.org/" + item.get("DOI", ""),
            "title": t,
            "year": (item.get("issued") or {}).get("date-parts", [[None]])[0][0],
            "doi": item.get("DOI"),
            "venue": " ".join(item.get("container-title") or []),
            "authors": ["%s %s" % (a.get("given", ""), a.get("family", "")) for a in item.get("author", [])],
            "abstract": item.get("abstract"),
        }, None
    return None, "crossref: no matching result"


def main():
    for label, doi, title in PAPERS:
        print("=" * 100)
        print("QUERY:", label)
        print("  lookup doi:", doi or "-", "| title:", title)
        found = None
        for name, fn in (("OpenAlex", openalex), ("Semantic Scholar", semantic), ("Crossref", crossref)):
            if name == "Semantic Scholar":
                time.sleep(1.5)
            result, err = fn(doi, title)
            print("  [%s] %s" % (name, "ok" if result else err))
            if result and not found:
                found = result
            if result and result.get("abstract"):
                found = result
                break
        if not found:
            print("  -> NOTHING FOUND")
            continue
        print("  via:", found["api"], "|", found["url"])
        print("  title:", found["title"])
        print("  authors:", ", ".join(found["authors"] or []))
        print("  year:", found["year"], "| venue:", found["venue"], "| doi:", found["doi"])
        abstract = (found.get("abstract") or "").strip()
        print("  abstract (%d chars): %s" % (len(abstract), abstract if abstract else "(none returned by any API)"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
