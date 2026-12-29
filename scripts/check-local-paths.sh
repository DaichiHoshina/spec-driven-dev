#!/usr/bin/env bash
# plugin に同梱する file に、個人の環境にしか無い path が混ざっていないかを数える。
# 1 件でも見つかれば該当行を出して exit 1。引数が無ければ repo root の同梱 dir を検査する。
# 出力: 1 行 1 判定 (PASS / FAIL)
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
if [ $# -gt 0 ]; then
  targets=("$@")
else
  targets=()
  for d in skills agents scripts templates guidelines; do
    [ -d "$root/$d" ] && targets+=("$root/$d")
  done
fi

# 検出する語: home の設定 dir と、利用者名を含む絶対 path
pattern='~/\.claude/|\$HOME/\.claude|\$\{HOME\}/\.claude|/Users/[A-Za-z0-9._-]+/|/home/[A-Za-z0-9._-]+/'
self="$root/scripts/check-local-paths.sh"

hits=""
if [ ${#targets[@]} -gt 0 ]; then
  hits=$(grep -rnE "$pattern" "${targets[@]}" 2>/dev/null | grep -v "^${self}:" || true)
fi

if [ -z "$hits" ]; then
  echo "PASS  local-paths  0 件"
  exit 0
fi
count=$(printf '%s\n' "$hits" | grep -c .)
echo "FAIL  local-paths  ${count} 件"
printf '%s\n' "$hits" | sed 's/^/      /'
exit 1
