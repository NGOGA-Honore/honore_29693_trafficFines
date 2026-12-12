# NGOGA Honore, 29693, group wed, TrafficFineTrack
# Phase IV - convert the raw ARFF file to a CSV file for the staging load.
# Only the file format changes: every value is copied as text, unchanged.
# ARFF quotes text with single quotes and writes \' inside a value;
# the CSV uses double quotes so SQL*Loader and SQL Developer can read it.
# A '?' (ARFF missing value) becomes an empty field.
# Usage (PowerShell, from the Phase4 folder):
#   py data\scripts\arff_to_csv.py data\raw\Traffic_violations_first5000.arff data\staging\traffic_violations_first5000.csv
import csv, sys

src, dst = sys.argv[1], sys.argv[2]
cols, rows = [], []
with open(src, encoding="utf-8-sig", newline="") as f:
    in_data = False
    for line in f:
        line = line.rstrip("\r\n")
        if not in_data:
            low = line.lower()
            if low.startswith("@attribute"):
                cols.append(line.split()[1])
            elif low.startswith("@data"):
                in_data = True
            continue
        if not line.strip():
            continue
        rec = next(csv.reader([line], quotechar="'", escapechar="\\",
                              skipinitialspace=False))
        rec = ["" if v == "?" else v for v in rec]
        if len(rec) != len(cols):
            sys.exit("Bad row (%d fields): %s" % (len(rec), line[:80]))
        rows.append(rec)

with open(dst, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, quoting=csv.QUOTE_ALL, lineterminator="\n")
    w.writerow(cols)
    w.writerows(rows)
print("columns:", len(cols), "rows written:", len(rows))
