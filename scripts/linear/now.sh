#!/usr/bin/env bash
# 日常で見るのはこの 2 つだけ:「現状把握」と「今何すべきか」。
# 使い方: scripts/linear/now.sh [--next <件数>]
source "$(dirname "$0")/_lib.sh"

next=3
[[ "${1:-}" == "--next" ]] && next="${2:-3}"

issues="$(olinear list --filter open --team "$LINEAR_TEAM" --workspace "$LINEAR_WORKSPACE")"

echo "■ 現状把握（進行中）"
jq -r '[.issues[] | select(.state.type=="started")]
       | if length==0 then "  （なし）" else .[] | "  \(.identifier)  \(.title)" end' <<<"$issues"

echo
echo "■ 今何すべきか（次の候補 ${next} 件）"
jq -r --argjson n "$next" '[.issues[] | select(.state.type=="unstarted")]
       | sort_by(.priority | if . == 0 then 5 else . end)
       | .[:$n]
       | if length==0 then "  （なし）" else .[] | "  \(.identifier)  \(.title)" end' <<<"$issues"
