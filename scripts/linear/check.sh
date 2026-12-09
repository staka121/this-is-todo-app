#!/usr/bin/env bash
# 決定の完了条件を判定する。/goal の判定役はこの出力の最終行だけを見ればよい。
#   GOAL MET: <ID>        … すべての条件を満たした
#   GOAL NOT MET: <ID>    … 満たしていない条件がある
#   GOAL TAMPERED: <ID>   … 完了判定が決定時から書き換えられている
# 使い方: scripts/linear/check.sh <THI-n>
source "$(dirname "$0")/_lib.sh"

id="${1:?Issue ID を指定してください}"
file="$(git rev-parse --show-toplevel)/goals/$id/check.sh"
[[ -x "$file" ]] || die "$file がありません（decide.sh --check で作られます）"

expected="$(olinear issue "$id" --workspace "$LINEAR_WORKSPACE" \
  | jq -r '.issue.description // ""' | grep -o 'check-sha256: [0-9a-f]\{64\}' | cut -d' ' -f2 || true)"
actual="$(shasum -a 256 "$file" | cut -d' ' -f1)"
if [[ -z "$expected" || "$expected" != "$actual" ]]; then
  echo "完了判定が Issue に記録された内容と一致しません（期待: ${expected:-なし} / 実際: $actual）"
  echo "GOAL TAMPERED: $id"
  exit 2
fi

if "$file"; then
  echo "GOAL MET: $id"
else
  echo "GOAL NOT MET: $id"
  exit 1
fi
