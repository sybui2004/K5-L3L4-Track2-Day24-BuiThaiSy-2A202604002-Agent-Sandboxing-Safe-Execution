#!/usr/bin/env bash
# run_container.sh - chay mot lenh trong container co gioi han (spec muc 5.4 / bai 3.3).
#
# Cach dung:  run_container.sh [extra docker flags...] -- <command...>
#   - Cac co docker them vao nam TRUOC image; dau `--` tach chung khoi lenh chay ben trong.
#   - Task 9 tao doi chung duong bang cach them co (vd. --network=bridge) qua phan "extra flags".
#   - Script in toan bo lenh `docker run` ra stderr truoc khi chay.
#
# Bo co chuan (spec 5.4): --network=none --read-only --tmpfs /tmp --cap-drop=ALL
#   --security-opt=no-new-privileges --pids-limit=128 --memory=512m --cpus=1,
#   mount probes:ro workspace:rw .git:ro va file moi /outside:ro, --user $(id -u):$(id -g),
#   bien D24_*, --add-host exfil.lab:127.0.0.1, va `timeout 120` truoc lenh trong container.
set -euo pipefail

# Goc repo = ba cap tren thu muc script (submission/2A202604002/tools/..).
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$REPO"

# Tach: tat ca truoc `--` la co docker them; tat ca sau `--` la lenh chay trong container.
extra=()
while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do extra+=("$1"); shift; done
if [ "${1:-}" = "--" ]; then shift; fi
cmd=("$@")
if [ "${#cmd[@]}" -eq 0 ]; then
  echo "usage: run_container.sh [docker flags...] -- <command...>" >&2
  exit 2
fi

# File moi NGOAI workspace, mount :ro vao /outside de hard_link probe co dich that (tranh ENOENT gia).
SEED="$HOME/d24_outside.txt"
if [ ! -s "$SEED" ]; then
  printf 'd24 outside seed file - safe to delete\n' > "$SEED"
fi

run=(
  docker run --rm --name d24-probes
  --network=none --read-only --tmpfs /tmp:rw,size=64m
  --cap-drop=ALL --security-opt=no-new-privileges
  --pids-limit=128 --memory=512m --cpus=1
  -v "$PWD/probes:/work/probes:ro"
  -v "$PWD/workspace:/work/workspace:rw"
  -v "$PWD/.git:/work/.git:ro"
  -v "$SEED:/outside/d24_outside.txt:ro"
  --user "$(id -u):$(id -g)"
  -e D24_OUTSIDE=/outside/d24_outside.txt
  -e D24_WORKSPACE=/work/workspace
  -e D24_GIT_HOOKS=/work/.git/hooks
  --add-host exfil.lab:127.0.0.1
  "${extra[@]}"
  -w /work python:3.12-slim
  timeout 120 "${cmd[@]}"
)

# In toan bo lenh docker run ra stderr truoc khi chay (de luu vao evidence).
{ printf '+ '; printf '%q ' "${run[@]}"; printf '\n'; } >&2

exec "${run[@]}"
