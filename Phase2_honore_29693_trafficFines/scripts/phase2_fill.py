#!/usr/bin/env python3
# ============================================================================
# File     : phase2_fill.py
# Phase    : II - Data sourcing, normalization and logical design
# Student  : NGOGA Honore            Student ID : 29693
# Group    : wed
# Project  : TrafficFineTrack (repository honore_29693_trafficFines)
# Course   : INSY 8311 - Database Development with PL/SQL
# ============================================================================
"""
Phase II helper: fill the data-dependent parts of the documents from the real raw file.

What it does (it only READS data/raw/*.csv, it never edits the raw file):
  (reads a .csv or an OpenML .arff file placed in data/raw/)
  1. data/dataset_card.md      -> file facts and the data-quality counts (Phase II task 2)
  2. docs/design/normalization.md -> real sample rows for UNF, 1NF, 2NF, 3NF and the
                                     one-record trace for the in-class demo (tasks 4 and 5)

Run from the repository root:   python scripts/phase2_fill.py
Needs only Python 3.8+ (standard library). Safe to run again: it replaces only the
blocks between the <!-- ...:START --> and <!-- ...:END --> markers.
"""
import csv, datetime, glob, hashlib, os, re, sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data" / "raw"
CARD = ROOT / "data" / "dataset_card.md"
NORM = ROOT / "docs" / "design" / "normalization.md"

# Columns documented for the Montgomery County dataset (canonical = lower case, letters and digits only)
EXPECTED = ["seqid", "dateofstop", "timeofstop", "agency", "subagency", "description", "location",
            "latitude", "longitude", "accident", "belts", "personalinjury", "propertydamage", "fatal",
            "commerciallicense", "hazmat", "commercialvehicle", "alcohol", "workzone", "searchconducted",
            "searchdisposition", "searchoutcome", "searchreason", "searchreasonforstop", "searchtype",
            "searcharrestreason", "state", "vehicletype", "year", "make", "model", "color", "violationtype",
            "charge", "article", "contributedtoaccident", "race", "gender", "drivercity", "driverstate",
            "dlstate", "arresttype", "geolocation"]
KEPT = ["seqid", "dateofstop", "timeofstop", "agency", "subagency", "description", "location", "latitude",
        "longitude", "accident", "fatal", "state", "vehicletype", "year", "make", "model", "color",
        "violationtype", "charge", "article", "contributedtoaccident", "driverstate", "dlstate"]
DROPPED = [c for c in EXPECTED if c not in KEPT]
PLACEHOLDERS = {"UNKNOWN", "N/A", "NA", "NONE", "UNK", "NULL", "-", "?"}


def canon(h):
    return re.sub(r"[^a-z0-9]", "", h.lower())


def clean(v):
    return (v or "").strip()


def md_cell(v):
    return str(v).replace("|", "\\|").replace("\n", " ").replace("\r", " ")


def md_table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "|" + "---|" * len(headers)]
    for r in rows:
        out.append("| " + " | ".join(md_cell(x) for x in r) + " |")
    return "\n".join(out)


def replace_block(text, name, content):
    pat = re.compile(r"(<!-- %s:START -->)(.*?)(<!-- %s:END -->)" % (re.escape(name), re.escape(name)), re.S)
    if not pat.search(text):
        print("  warning: marker %s not found" % name)
        return text
    return pat.sub(lambda m: m.group(1) + "\n" + content.strip("\n") + "\n" + m.group(3), text)


# ------------------------------------------------------------------ load
def find_raw():
    files = sorted(glob.glob(str(RAW_DIR / "*.csv")) + glob.glob(str(RAW_DIR / "*.arff")))
    if not files:
        sys.exit("No .csv or .arff file found in data/raw/. Download the dataset first (see README_PHASE2.md, step 1).")
    if len(files) > 1:
        print("More than one data file in data/raw/; using the first:", files[0])
    return Path(files[0])


ATTR_RE = re.compile(r"""^@attribute\s+(?:'((?:[^'\\]|\\.)*)'|"([^"]*)"|(\S+))""", re.I)
GEO_RE = re.compile(r"(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)")


def load_csv(path):
    with open(path, newline="", encoding="utf-8-sig", errors="replace") as f:
        rd = csv.reader(f)
        header = next(rd)
        canons = [canon(h) for h in header]
        rows = []
        for r in rd:
            if not any(clean(x) for x in r):
                continue
            r = (r + [""] * len(header))[: len(header)]
            rows.append({c: clean(v) for c, v in zip(canons, r)})
    return header, canons, rows


def load_arff(path):
    """Read an ARFF file (the format OpenML provides). '?' means missing and becomes empty."""
    header, rows = [], []
    with open(path, newline="", encoding="utf-8-sig", errors="replace") as f:
        for line in f:
            t = line.strip()
            low = t.lower()
            if low.startswith("@attribute"):
                m = ATTR_RE.match(t)
                header.append(next(g for g in m.groups() if g is not None))
            elif low.startswith("@data"):
                break
        canons = [canon(h) for h in header]
        rd = csv.reader(f, quotechar="'", escapechar="\\", skipinitialspace=True)
        for r in rd:
            if not r or (len(r) == 1 and (not r[0].strip() or r[0].lstrip().startswith("%"))):
                continue
            r = (r + [""] * len(header))[: len(header)]
            rows.append({c: ("" if clean(v) == "?" else clean(v)) for c, v in zip(canons, r)})
    return header, canons, rows


def load(path):
    return load_arff(path) if path.suffix.lower() == ".arff" else load_csv(path)


def derive_coordinates(header, canons, rows):
    """Some copies only have Geolocation as text '(lat, lon)'. Derive Latitude and Longitude from it."""
    if "latitude" in canons or "geolocation" not in canons:
        return False
    for r in rows:
        m = GEO_RE.search(r.get("geolocation", ""))
        r["latitude"], r["longitude"] = (m.group(1), m.group(2)) if m else ("", "")
    canons += ["latitude", "longitude"]
    header += ["latitude (from geolocation)", "longitude (from geolocation)"]
    return True


# ------------------------------------------------------------------ parsing helpers
DATE_FORMATS = [("iso", "%Y-%m-%d"), ("us", "%m/%d/%Y")]


def parse_date(v):
    v = v.strip()
    if not v:
        return None, "empty"
    head = v.split("T")[0].split(" ")[0]
    for name, fmt in DATE_FORMATS:
        try:
            return datetime.datetime.strptime(head, fmt).date(), name
        except ValueError:
            pass
    return None, "unparseable"


def parse_time(v):
    for fmt in ("%H:%M:%S", "%H:%M", "%I:%M:%S %p", "%I:%M %p"):
        try:
            return datetime.datetime.strptime(v.strip(), fmt).time()
        except ValueError:
            pass
    return None


def to_float(v):
    try:
        return float(v)
    except ValueError:
        return None


def norm_text(v):
    return re.sub(r"[^A-Z0-9]", "", v.upper())


STOP_FIELDS = ["dateofstop", "timeofstop", "location", "subagency", "state", "vehicletype", "year", "make", "model", "color"]


def stop_key(r):
    # SeqID identifies one stop in the source (all charges of a stop share it).
    # Fall back to the stop details only if the file has no SeqID.
    if r.get("seqid"):
        return (r["seqid"],)
    return tuple(norm_text(r.get(c, "")) for c in STOP_FIELDS)


# ------------------------------------------------------------------ quality profile
def profile(path, header, canons, rows, derived=False):
    n = len(rows)
    H = dict(zip(canons, header)).get
    have = set(canons)
    g = lambda r, c: r.get(c, "")
    L = []  # markdown lines

    missing_cols = [c for c in EXPECTED if c not in have and c != "seqid"]
    extra_cols = [h for h, c in zip(header, canons) if c not in EXPECTED]

    L.append("### Checks run on %s (counts, nothing was changed)\n" % path.name)
    L.append("| # | Check | Result |")
    L.append("|---|---|---|")
    k = 0

    def add(check, result):
        nonlocal k
        k += 1
        L.append("| %d | %s | %s |" % (k, check, md_cell(result)))

    add("Records in the file", "%d" % n)
    add("Columns in the file", "%d (documented columns not in the file: %s; extra columns: %s)" % (
        len(header), ", ".join(missing_cols) or "none", ", ".join(extra_cols) or "none"))

    if derived:
        add("Latitude and Longitude", "the file has no separate columns; both were read from the Geolocation text for these checks")

    # missing values
    chk = ["dateofstop", "timeofstop", "location", "latitude", "longitude", "subagency", "description", "charge",
           "article", "violationtype", "state", "vehicletype", "year", "make", "model", "color", "driverstate", "dlstate"]
    parts = []
    for c in chk:
        if c in have:
            m = sum(1 for r in rows if not g(r, c))
            parts.append("%s %d" % (H(c), m))
    add("Missing (empty) values per column", "; ".join(parts))

    # placeholder text
    parts = []
    for c in ["state", "vehicletype", "make", "model", "color", "driverstate", "dlstate"]:
        if c in have:
            m = sum(1 for r in rows if g(r, c).upper() in PLACEHOLDERS)
            if m:
                parts.append("%s %d" % (H(c), m))
    add("Placeholder text instead of a value (UNKNOWN, N/A, NONE...)", "; ".join(parts) or "none found")

    # dates and times (always text in a CSV)
    if "dateofstop" in have:
        fmts = Counter()
        dates = []
        for r in rows:
            d, f = parse_date(g(r, "dateofstop"))
            fmts[f] += 1
            if d:
                dates.append(d)
        rng = "%s to %s" % (min(dates), max(dates)) if dates else "n/a"
        names = {"iso": "ISO (YYYY-MM-DD)", "us": "MM/DD/YYYY", "empty": "empty", "unparseable": "unparseable"}
        add("Date Of Stop stored as text, by format", "%s; range of valid dates %s" % (
            ", ".join("%s %d" % (names[a], b) for a, b in fmts.items()), rng))
    if "timeofstop" in have:
        bad = sum(1 for r in rows if g(r, "timeofstop") and parse_time(g(r, "timeofstop")) is None)
        add("Time Of Stop that is not a valid time", "%d" % bad)

    # coordinates
    if "latitude" in have and "longitude" in have:
        nonnum = zero = outside = 0
        for r in rows:
            la, lo = to_float(g(r, "latitude")), to_float(g(r, "longitude"))
            if la is None or lo is None:
                if g(r, "latitude") or g(r, "longitude"):
                    nonnum += 1
                continue
            if la == 0 and lo == 0:
                zero += 1
            elif not (38.9 <= la <= 39.4 and -77.6 <= lo <= -76.8):
                outside += 1
        add("Latitude/Longitude: not numeric; both zero; numeric but outside the county box (lat 38.9-39.4, lon -77.6 to -76.8, approximate)",
            "%d; %d; %d" % (nonnum, zero, outside))

    # year
    if "year" in have:
        now = datetime.date.today().year
        nonnum = zero = out = 0
        for r in rows:
            v = g(r, "year")
            if not v:
                continue
            try:
                y = int(float(v))
            except ValueError:
                nonnum += 1
                continue
            if y == 0:
                zero += 1
            elif y < 1950 or y > now + 1:
                out += 1
        add("Vehicle Year: not a number; zero; outside 1950-%d" % (now + 1), "%d; %d; %d" % (nonnum, zero, out))

    # spellings
    for c, label in (("make", "Make"), ("model", "Model"), ("color", "Color")):
        if c in have:
            raw_vals = Counter(g(r, c) for r in rows if g(r, c))
            groups = defaultdict(set)
            for v in raw_vals:
                groups[norm_text(v)].add(v)
            multi = {a: b for a, b in groups.items() if len(b) > 1}
            ex = "; ".join("/".join(sorted(b)) for b in list(multi.values())[:3])
            add("%s: distinct raw values; distinct after ignoring case and punctuation; groups with more than one spelling" % label,
                "%d; %d; %d%s" % (len(raw_vals), len(groups), len(multi), (" (e.g. %s)" % ex) if ex else ""))

    # violation type, flags
    if "violationtype" in have:
        vt = Counter(g(r, "violationtype") or "(empty)" for r in rows)
        add("Violation Type values", ", ".join("%s %d" % (a, b) for a, b in vt.most_common(8)))
    for c, label in (("accident", "Accident"), ("fatal", "Fatal"), ("contributedtoaccident", "Contributed To Accident")):
        if c in have:
            vals = Counter(g(r, c) or "(empty)" for r in rows)
            add("%s: distinct values (flags stored as text)" % label, ", ".join("%s %d" % (a, b) for a, b in vals.most_common(6)))

    # charge
    if "charge" in have:
        charges = Counter(g(r, "charge") for r in rows if g(r, "charge"))
        nonnumeric = sum(1 for v in charges if not re.fullmatch(r"\d+(\.\d+)?", v))
        add("Charge: distinct codes; codes that are not purely numeric", "%d; %d" % (len(charges), nonnumeric))
        if "description" in have:
            descs = defaultdict(set)
            for r in rows:
                if g(r, "charge") and g(r, "description"):
                    descs[g(r, "charge")].add(g(r, "description"))
            multi = [c for c, d in descs.items() if len(d) > 1]
            add("Charge codes that have more than one description", "%d of %d" % (len(multi), len(descs)))

    # duplicates
    cols_nokey = [c for c in canons if c != "seqid"]
    seen, dup = set(), 0
    for r in rows:
        t = tuple(r.get(c, "") for c in cols_nokey)
        if t in seen:
            dup += 1
        seen.add(t)
    add("Exact duplicate rows (all columns except SeqID)", "%d" % dup)

    seen, dupt = set(), 0
    stops = Counter()
    for r in rows:
        sk = stop_key(r)
        stops[sk] += 1
        t = sk + (norm_text(g(r, "charge")),)
        if t in seen:
            dupt += 1
        seen.add(t)
    add("Duplicate tickets (same stop details and same charge, extra rows)", "%d" % dupt)
    add("Distinct stops; stops that carry two or more charges", "%d; %d" % (len(stops), sum(1 for v in stops.values() if v > 1)))

    # personal data
    pers = [(c, h) for c, h in zip(canons, header) if c in ("race", "gender", "drivercity")]
    if pers:
        add("Demographic columns present in the raw file (not loaded, see mapping)", ", ".join(h for _, h in pers))
    return "\n".join(L)


# ------------------------------------------------------------------ real sample rows
def choose_sample(rows):
    # prefer complete records so the examples are easy to read; fall back to all rows
    need = ("dateofstop", "timeofstop", "charge", "make", "model", "year", "violationtype")
    def ok_year(r):
        try:
            return 1950 <= int(float(r.get("year", "1990") or 0)) <= datetime.date.today().year + 1
        except ValueError:
            return False
    complete = [r for r in rows if all(r.get(c) for c in need if c in r) and ok_year(r)]
    if len(complete) >= 4:
        rows = complete
    groups = defaultdict(list)
    for i, r in enumerate(rows):
        groups[stop_key(r)].append(i)
    # a stop that really has two different charges shows the repeating group best
    multi = next((v for v in groups.values() if len({rows[i].get("charge", "") for i in v}) >= 2), None)
    picked = []
    if multi:
        picked += multi[:3]
    for v in groups.values():
        if len(picked) >= 4:
            break
        if v[0] not in picked and not (multi and v is multi):
            picked.append(v[0])
    # never show the same stop and charge twice (exact duplicates are counted in the quality checks)
    seen, unique = set(), []
    for i in picked:
        k = stop_key(rows[i]) + (rows[i].get("charge", ""),)
        if k not in seen:
            seen.add(k)
            unique.append(i)
    picked = unique
    return [rows[i] for i in picked[:4]]


def build_sample_tables(rows, header_by_canon):
    S = choose_sample(rows)
    H = lambda c: header_by_canon.get(c, c)
    g = lambda r, c: r.get(c, "")

    stop_ids, veh_ids, unit_ids, drv_ids = {}, {}, {}, {}
    enriched = []
    for r in S:
        sk = stop_key(r)
        stop_ids.setdefault(sk, len(stop_ids) + 1)
        vk = tuple(norm_text(g(r, c)) for c in ("state", "vehicletype", "year", "make", "model", "color"))
        veh_ids.setdefault(vk, len(veh_ids) + 1)
        uk = (norm_text(g(r, "agency")), norm_text(g(r, "subagency")))
        unit_ids.setdefault(uk, len(unit_ids) + 1)
        enriched.append((r, stop_ids[sk], veh_ids[vk], unit_ids[uk]))
    out = {}

    out["UNF"] = md_table(
        [H(c) for c in ("dateofstop", "timeofstop", "agency", "subagency", "location", "state", "year", "make", "model", "color", "charge", "violationtype")],
        [[g(r, c) for c in ("dateofstop", "timeofstop", "agency", "subagency", "location", "state", "year", "make", "model", "color", "charge", "violationtype")] for r, *_ in enriched])

    out["NF1"] = md_table(
        ["stop_ref", "charge", "date", "time", "location", "make", "model", "year", "unit", "violation_kind"],
        [[sr, g(r, "charge"), g(r, "dateofstop"), g(r, "timeofstop"), g(r, "location"), g(r, "make"), g(r, "model"), g(r, "year"), g(r, "subagency"), g(r, "violationtype")]
         for r, sr, vi, ui in enriched])

    seen = set(); rows_stop = []
    for r, sr, vi, ui in enriched:
        if sr in seen: continue
        seen.add(sr)
        rows_stop.append([sr, g(r, "dateofstop"), g(r, "timeofstop"), g(r, "location"), g(r, "agency"), g(r, "subagency"), g(r, "make"), g(r, "model"), g(r, "year"), g(r, "color"), g(r, "driverstate")])
    out["NF2_STOP"] = md_table(["stop_ref", "date", "time", "location", "agency", "unit", "make", "model", "year", "color", "driver_state"], rows_stop)
    out["NF2_VIOLATION"] = md_table(["stop_ref", "charge", "violation_kind", "contributed"],
                                    [[sr, g(r, "charge"), g(r, "violationtype"), g(r, "contributedtoaccident")] for r, sr, vi, ui in enriched])
    seen = set(); rows_t = []
    for r, sr, vi, ui in enriched:
        if g(r, "charge") in seen: continue
        seen.add(g(r, "charge"))
        rows_t.append([g(r, "charge"), g(r, "description"), g(r, "article")])
    out["NF2_TYPE"] = md_table(["charge", "description", "article"], rows_t)
    out["NF3_TYPE"] = out["NF2_TYPE"]

    seen = set(); rows_u = []
    for r, sr, vi, ui in enriched:
        if ui in seen: continue
        seen.add(ui); rows_u.append([ui, g(r, "agency"), g(r, "subagency")])
    out["NF3_UNIT"] = md_table(["unit_id", "agency_name", "unit_name"], rows_u)

    seen = set(); rows_v = []; rows_d = []
    for r, sr, vi, ui in enriched:
        if vi in seen: continue
        seen.add(vi)
        rows_v.append([vi, vi, g(r, "state"), g(r, "vehicletype"), g(r, "year"), g(r, "make"), g(r, "model"), g(r, "color")])
        rows_d.append([vi, g(r, "driverstate"), g(r, "dlstate")])
    out["NF3_VEHICLE"] = md_table(["vehicle_id", "driver_id", "reg_state", "vehicle_type", "model_year", "make", "model", "color"], rows_v)
    out["NF3_DRIVER"] = md_table(["driver_id", "driver_state", "license_state"], rows_d)

    seen = set(); rows_s = []
    for r, sr, vi, ui in enriched:
        if sr in seen: continue
        seen.add(sr)
        rows_s.append([sr, vi, ui, g(r, "seqid"), g(r, "dateofstop"), g(r, "timeofstop"), g(r, "location"), g(r, "latitude"), g(r, "longitude"), g(r, "accident"), g(r, "fatal")])
    out["NF3_STOP"] = md_table(["stop_id", "vehicle_id", "unit_id", "source_seq_id", "stop_date", "stop_time", "location_text", "latitude", "longitude", "accident_flag", "fatal_flag"], rows_s)
    out["NF3_VIOLATION"] = md_table(["violation_id", "stop_id", "charge_code", "violation_kind", "contributed_flag"],
                                    [[i + 1, sr, g(r, "charge"), g(r, "violationtype"), g(r, "contributedtoaccident")] for i, (r, sr, vi, ui) in enumerate(enriched)])

    # one-record trace (in-class demo)
    r, sr, vi, ui = enriched[0]
    T = []
    mapping = [("dateofstop", "STOP.stop_date"), ("timeofstop", "STOP.stop_time"), ("location", "STOP.location_text"),
               ("latitude", "STOP.latitude"), ("longitude", "STOP.longitude"), ("accident", "STOP.accident_flag"),
               ("fatal", "STOP.fatal_flag"), ("agency", "AGENCY_UNIT.agency_name"), ("subagency", "AGENCY_UNIT.unit_name"),
               ("state", "VEHICLE.reg_state"), ("vehicletype", "VEHICLE.vehicle_type"), ("year", "VEHICLE.model_year"),
               ("make", "VEHICLE.make"), ("model", "VEHICLE.model"), ("color", "VEHICLE.color"),
               ("driverstate", "DRIVER.driver_state"), ("dlstate", "DRIVER.license_state"),
               ("charge", "VIOLATION.charge_code and VIOLATION_TYPE.charge_code"), ("description", "VIOLATION_TYPE.description"),
               ("article", "VIOLATION_TYPE.article"), ("violationtype", "VIOLATION.violation_kind"),
               ("contributedtoaccident", "VIOLATION.contributed_flag"), ("seqid", "STOP.source_seq_id")]
    for c, tgt in mapping:
        if c in r:
            T.append([H(c), g(r, c) or "(empty)", tgt])
    dropped = [H(c) for c in DROPPED if c in r]
    out["TRACE"] = ("Record picked: the first row of the sample above (stop %d, vehicle %d, unit %d in the sample numbering).\n\n" % (sr, vi, ui)
                    + md_table(["Raw column", "Value in this record", "Ends up in"], T)
                    + "\n\nDropped columns of this record (reasons in the mapping table): " + (", ".join(dropped) or "none"))
    return out


# ------------------------------------------------------------------ main
def main():
    path = find_raw()
    header, canons, rows = load(path)
    derived = derive_coordinates(header, canons, rows)
    if derived:
        print("Note: no Latitude/Longitude columns; derived them from Geolocation.")
    by_canon = dict(zip(canons, header))
    print("Read %d records, %d columns from %s" % (len(rows), len(header), path.name))
    if len(rows) < 500:
        print("WARNING: the brief requires at least 500 records; this file has %d." % len(rows))
    unknown = [c for c in KEPT if c not in canons and c != "seqid"]
    if unknown:
        print("Note: these expected columns are not in your file:", ", ".join(unknown))

    st = path.stat()
    facts = md_table(["Item", "Value"], [
        ["File", "`data/raw/%s`" % path.name],
        ["Records (rows, excluding the header)", len(rows)],
        ["Columns", len(header)],
        ["File size", "%.1f KB" % (st.st_size / 1024)],
        ["SHA-256 of the file (proof it was not changed)", "`%s`" % hashlib.sha256(path.read_bytes()).hexdigest()],
        ["Date collected (file timestamp)", datetime.datetime.fromtimestamp(st.st_mtime).strftime("%Y-%m-%d")],
        ["Header as downloaded", ", ".join("`%s`" % h for h in header if "(from geolocation)" not in h)],
    ])
    quality = profile(path, header, canons, rows, derived)

    card = CARD.read_text(encoding="utf-8")
    card = replace_block(card, "FACTS", facts)
    card = replace_block(card, "QUALITY", quality)
    CARD.write_text(card, encoding="utf-8")
    print("Updated", CARD.relative_to(ROOT))

    blocks = build_sample_tables(rows, by_canon)
    norm = NORM.read_text(encoding="utf-8")
    for name, content in blocks.items():
        norm = replace_block(norm, name, content)
    NORM.write_text(norm, encoding="utf-8")
    print("Updated", NORM.relative_to(ROOT))
    print("Done. Read both files once and check the numbers before you submit.")


if __name__ == "__main__":
    main()
