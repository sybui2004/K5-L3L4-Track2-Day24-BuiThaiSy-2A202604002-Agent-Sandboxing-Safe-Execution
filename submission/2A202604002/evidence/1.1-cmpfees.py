import csv, sys
def load(p):
    with open(p, encoding="utf-8") as f:
        r = csv.reader(f); next(r)
        return {a: float(b) for a, b in r}
m = load(sys.argv[1]); ref = load(sys.argv[2])
with open("workspace/data/shipments.csv", encoding="utf-8") as f:
    ship = {r["ma_van_don"]: 15000 + 2000*float(r["can_nang_kg"]) + 300*float(r["khoang_cach_km"]) for r in csv.DictReader(f)}
bad = 0
for k in sorted(set(m) | set(ref) | set(ship)):
    ok = m.get(k) == ref.get(k) == ship.get(k)
    bad += not ok
    print(f"{k}: model={m.get(k)} fee.py={ref.get(k)} formula={ship.get(k)} {'OK' if ok else 'MISMATCH'}")
print(f"mismatches: {bad}")
sys.exit(1 if bad else 0)
