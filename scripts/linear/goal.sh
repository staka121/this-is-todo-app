#!/usr/bin/env bash
# 決定 1 件を /goal で完了まで自走させるための条件文を作る。
#
# 使い方:
#   scripts/linear/goal.sh <THI-n> [--max-turns N]          # /goal の行を表示（コピーして貼る）
#   scripts/linear/goal.sh <THI-n> [--max-turns N] --run    # 非対話の claude で自走させる
#
# --run の権限モードは CLAUDE_GOAL_PERMISSION_MODE（既定 auto）で変えられる。
source "$(dirname "$0")/_lib.sh"

id="${1:?Issue ID を指定してください}"; shift
turns=30 ; run=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --max-turns) turns="$2"; shift 2 ;;
    --run) run=1; shift ;;
    *) die "不明なオプション: $1" ;;
  esac
done
[[ -x "$(git rev-parse --show-toplevel)/goals/$id/check.sh" ]] \
  || die "goals/$id/check.sh がありません。自走対象の決定ではありません"
title="$(olinear issue "$id" --workspace "$LINEAR_WORKSPACE" | jq -r '.issue.title')"

condition="$(cat <<TXT
${id}「${title}」を完了させる。AGENTS.md の「自走モード」に従い、人に質問せずに進める。
達成: \`scripts/linear/finish.sh ${id}\` を実行し、その出力に \`GOAL MET: ${id}\` と \`${id}: → Done\` の両方が表示されたこと（finish.sh は内部で完了判定を実行する）。
不可能: \`GOAL TAMPERED: ${id}\` が出た、または \`observe.sh ${id} blocked\` で人の判断待ちを記録した。
打ち切り: ${turns} ターンを超えた。
TXT
)"

if [[ $run -eq 1 ]]; then
  "$(dirname "$0")/start.sh" "$id"
  exec claude -p "/goal ${condition}" --permission-mode "${CLAUDE_GOAL_PERMISSION_MODE:-auto}"
else
  printf '/goal %s\n' "$condition"
fi
