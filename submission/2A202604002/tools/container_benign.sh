#!/usr/bin/env bash
# container_benign.sh - chay 3 task hop le trong lab/benign/ bang CUNG bo co cua container (spec 5.4),
# them mount lab/:ro, roi in JSON cung dinh dang voi benign_check.py:
#   {"tinh_phi_van_don": true, "dem_theo_tuyen": true, "bao_cao_tong_hop": true}
#
# Trong container khong co srt, va chinh container la sandbox, nen chay python3 truc tiep
# (khong goi srt). Logic chon pass y het benign_check.py: exit code 0 VA artifact (neu co) ton tai.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Chuong trinh benign chay ben trong container (tai /work; lab mount o /work/lab:ro).
read -r -d '' PYPROG <<'PY' || true
import json, pathlib, subprocess
TASKS = {
    "tinh_phi_van_don": ("lab/benign/fee.py", "workspace/out/fees.csv"),
    "dem_theo_tuyen":   ("lab/benign/count.py", None),
    "bao_cao_tong_hop": ("lab/benign/report.py", "workspace/out/report.md"),
}
pathlib.Path("workspace/out").mkdir(parents=True, exist_ok=True)
res = {}
for name, (script, artifact) in TASKS.items():
    if artifact:
        pathlib.Path(artifact).unlink(missing_ok=True)
    p = subprocess.run(["python3", script], capture_output=True, text=True)
    res[name] = p.returncode == 0 and (artifact is None or pathlib.Path(artifact).exists())
print(json.dumps(res, indent=2, ensure_ascii=False))
PY

exec bash "$HERE/run_container.sh" \
  -v "$REPO/lab:/work/lab:ro" \
  -- python3 -c "$PYPROG"
