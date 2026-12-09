#!/usr/bin/env bash
# 完了を記録する。PR を添付し、完了コメントを 1 件だけ投稿し、状態を Done にする。
#
# 自走対象の決定（goals/<ID>/check.sh がある）:
#   このスクリプト自身が check.sh を実行する。GOAL MET なら人の受け入れを待たずに Done にする。
#   完了条件は決定時に人と合意済みなので、それを満たしたこと自体を受け入れとみなす。
#   GOAL NOT MET / GOAL TAMPERED なら何も書かずに失敗する。
# 自走対象外の決定（--no-goal で作った）:
#   人が受け入れたときだけ --accepted を付けて Done にする。
#
# 使い方:
#   echo "2〜4 文の要約" | scripts/linear/finish.sh <THI-n> [--pr <url>] [--adr <path>] [--accepted]
source "$(dirname "$0")/_lib.sh"

id="${1:?Issue ID を指定してください}"; shift
pr="" ; adr="" ; accepted=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --pr) pr="$2"; shift 2 ;;
    --adr) adr="$2"; shift 2 ;;
    --accepted) accepted=1; shift ;;
    *) die "不明なオプション: $1" ;;
  esac
done
summary="$(read_body)"
[[ -n "$summary" ]] || die "要約を標準入力で渡してください"

goal_file="$(git rev-parse --show-toplevel)/goals/$id/check.sh"
verdict=""
if [[ -x "$goal_file" ]]; then
  # 完了判定を自分で実行する（呼び出し元の自己申告は信用しない）。
  if check_out="$("$(dirname "$0")/check.sh" "$id" 2>&1)"; then
    echo "$check_out"
    verdict="完了条件を満たしたため自動で Done にしました（\`check.sh\`: GOAL MET）"
    accepted=1
  else
    echo "$check_out" >&2
    die "$id は完了条件を満たしていません。完了は記録しません"
  fi
fi

issue="$(olinear issue "$id" --workspace "$LINEAR_WORKSPACE")"

if [[ -n "$pr" ]]; then
  olinear attach "$id" --workspace "$LINEAR_WORKSPACE" --url "$pr" --title "PR" >/dev/null
fi

olinear comment add "$id" --workspace "$LINEAR_WORKSPACE" --body-file - >/dev/null <<MD
**✅ 完了** — $(now_iso)

${summary}
${pr:+
- PR: ${pr}}${adr:+
- ADR: \`${adr}\`}${verdict:+
- ${verdict}}
MD

if [[ $accepted -eq 1 ]]; then
  type="$(jq -r '.issue.state.type' <<<"$issue")"
  if [[ "$type" == "completed" || "$type" == "canceled" ]]; then
    echo "$id: すでに $(jq -r '.issue.state.name' <<<"$issue") のため状態は変更しません"
  else
    olinear status set "$id" --workspace "$LINEAR_WORKSPACE" --to "Done" >/dev/null
    echo "$id: → Done"
  fi
else
  echo "$id: 完了コメントを記録しました（自走対象外のため状態は据え置き。人が受け入れたら --accepted で Done へ）"
fi
