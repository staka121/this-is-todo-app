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
# --ship（自走の既定）:
#   完了判定のあと、ブランチを push し、PR を作ってマージしてから Done にする。
#   push の前に scripts/secrets/scan.sh で秘密情報を検査し、見つかれば止まる。
#   作業ツリーがきれい（すべてコミット済み）でないと失敗する。マージできなければ Done にしない。
#
# 使い方:
#   echo "2〜4 文の要約" | scripts/linear/finish.sh <THI-n> [--ship] [--pr <url>] [--adr <path>] [--accepted]
source "$(dirname "$0")/_lib.sh"

id="${1:?Issue ID を指定してください}"; shift
pr="" ; adr="" ; accepted=0 ; ship=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --pr) pr="$2"; shift 2 ;;
    --adr) adr="$2"; shift 2 ;;
    --accepted) accepted=1; shift ;;
    --ship) ship=1; shift ;;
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

issue="$(olinear issue "$id")"

if [[ $ship -eq 1 ]]; then
  command -v gh >/dev/null || die "gh が必要です"
  [[ -z "$(git status --porcelain)" ]] || die "未コミットの変更があります。すべてコミットしてから --ship してください"
  branch="$(git branch --show-current)"
  base="${SHIP_BASE:-main}"
  [[ -n "$branch" && "$branch" != "$base" ]] || die "$base 以外のブランチで実行してください（現在: ${branch:-detached}）"
  # 公開リポジトリなので、push する前に秘密情報が入っていないかを確かめる。
  git fetch -q origin "$base" || die "origin/$base を取得できませんでした"
  "$(git rev-parse --show-toplevel)/scripts/secrets/scan.sh" --range "origin/$base..HEAD" >&2 \
    || die "秘密情報の可能性がある変更があります（betterleaks）。取り除いてから再実行してください"
  git push -u origin "$branch" >&2 || die "push に失敗しました"
  pr="$(gh pr view "$branch" --json url,state --jq 'select(.state=="OPEN") | .url' 2>/dev/null || true)"
  if [[ -z "$pr" ]]; then
    title="$id: $(jq -r '.issue.title' <<<"$issue")"
    pr="$(gh pr create --base "$base" --head "$branch" --title "$title" --body-file - <<MD
${summary}

- Linear: $(jq -r '.issue.url' <<<"$issue")
- 完了判定: \`scripts/linear/check.sh ${id}\` → GOAL MET

🤖 Generated with [Claude Code](https://claude.com/claude-code)
MD
)" || die "PR の作成に失敗しました"
  fi
  gh pr merge "$pr" --merge >&2 || die "PR をマージできませんでした（$pr）。競合を解消してから再実行してください"
  [[ "$(gh pr view "$pr" --json state --jq .state)" == "MERGED" ]] || die "PR がマージされていません（$pr）"
  echo "マージしました: $pr"
fi

if [[ -n "$pr" ]]; then
  olinear attach "$id" --url "$pr" --title "PR" >/dev/null
fi

olinear comment add "$id" --body-file - >/dev/null <<MD
**✅ 完了** — $(now_iso)

${summary}
${pr:+
- PR: ${pr}$([[ $ship -eq 1 ]] && echo "（マージ済み）")}${adr:+
- ADR: \`${adr}\`}${verdict:+
- ${verdict}}
MD

if [[ $accepted -eq 1 ]]; then
  type="$(jq -r '.issue.state.type' <<<"$issue")"
  if [[ "$type" == "completed" || "$type" == "canceled" ]]; then
    echo "$id: すでに $(jq -r '.issue.state.name' <<<"$issue") のため状態は変更しません"
  else
    olinear status set "$id" --to "Done" >/dev/null
    echo "$id: → Done"
  fi
else
  echo "$id: 完了コメントを記録しました（自走対象外のため状態は据え置き。人が受け入れたら --accepted で Done へ）"
fi
