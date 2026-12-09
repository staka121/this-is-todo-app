#!/usr/bin/env bash
# 決定 1 件を /goal で完了まで自走させるための条件文を作る。
#
# 使い方:
#   scripts/linear/goal.sh <THI-n> [--max-turns N]          # /goal の行を表示（コピーして貼る）
#   scripts/linear/goal.sh <THI-n> [--max-turns N] --launch # Orca の新しいワークツリーで claude を起動し /goal を送る（既定の使い方）
#   scripts/linear/goal.sh <THI-n> [--max-turns N] --run    # このワークツリーで非対話の claude を走らせる
#   --dry-run を付けると、実行するコマンドを表示するだけ。
#
# --launch は decide スキルの最後で AI が実行する。人が /goal を打つ必要はない。
# 新しいワークツリーは現在のブランチから作るので、決定の成果物（goals/<ID>/ や受け入れテスト）を先にコミットしておく。
# --run の権限モードは CLAUDE_GOAL_PERMISSION_MODE（既定 auto）で変えられる。
source "$(dirname "$0")/_lib.sh"

id="${1:?Issue ID を指定してください}"; shift
turns=30 ; mode=print ; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --max-turns) turns="$2"; shift 2 ;;
    --run) mode=run; shift ;;
    --launch) mode=launch; shift ;;
    --dry-run) dry=1; shift ;;
    *) die "不明なオプション: $1" ;;
  esac
done
[[ -x "$(git rev-parse --show-toplevel)/goals/$id/check.sh" ]] \
  || die "goals/$id/check.sh がありません。自走対象の決定ではありません"
title="$(olinear issue "$id" --workspace "$LINEAR_WORKSPACE" | jq -r '.issue.title')"

condition="$(cat <<TXT
${id}「${title}」を完了させる。AGENTS.md の「自走モード」に従い、人に質問せずに進める。
達成: 変更をすべてコミットしたうえで \`scripts/linear/finish.sh ${id} --ship\` を実行し、その出力に \`GOAL MET: ${id}\`、\`マージしました\`、\`${id}: → Done\` のすべてが表示されたこと（finish.sh は内部で完了判定し、PR を作ってマージする）。
不可能: \`GOAL TAMPERED: ${id}\` が出た、または \`observe.sh ${id} blocked\` で人の判断待ちを記録した。
打ち切り: ${turns} ターンを超えた。
TXT
)"
# ターミナルへの送信で途中送信されないよう、1 行にまとめる。
condition="$(tr '\n' ' ' <<<"$condition" | sed 's/ *$//')"

case "$mode" in
  print)
    printf '/goal %s\n' "$condition" ;;
  run)
    if [[ $dry -eq 1 ]]; then echo "claude -p \"/goal …\" --permission-mode ${CLAUDE_GOAL_PERMISSION_MODE:-auto}"; exit 0; fi
    "$(dirname "$0")/start.sh" "$id"
    exec claude -p "/goal ${condition}" --permission-mode "${CLAUDE_GOAL_PERMISSION_MODE:-auto}" ;;
  launch)
    root="$(git rev-parse --show-toplevel)"
    # 新しいワークツリーに決定の成果物が入っているよう、コミット済みであることを確かめる。
    git -C "$root" ls-files --error-unmatch "goals/$id/check.sh" >/dev/null 2>&1 \
      || die "goals/$id/check.sh がコミットされていません。決定の成果物をコミットしてから --launch してください"
    [[ -z "$(git -C "$root" status --porcelain -- goals docs e2e GLOSSARY.md 2>/dev/null)" ]] \
      || die "goals/ docs/ e2e/ GLOSSARY.md に未コミットの変更があります。コミットしてから --launch してください"
    base="$(git -C "$root" branch --show-current)"
    [[ -n "$base" ]] || die "ブランチ上にいません（detached HEAD）"
    name="$(tr '[:upper:]' '[:lower:]' <<<"$id")-goal"
    cmd=("$ORCA" worktree create --name "$name" --linear-issue "$id" --base-branch "$base" \
         --agent claude --surface terminal --prompt "/goal ${condition}" --json)
    if [[ $dry -eq 1 ]]; then printf '%q ' "${cmd[@]}"; echo; exit 0; fi
    "$(dirname "$0")/start.sh" "$id"
    out="$("${cmd[@]}")" || die "orca worktree create に失敗しました: $out"
    [[ "$(jq -r '.ok' <<<"$out")" == "true" ]] || { jq '.error' <<<"$out" >&2; die "orca worktree create に失敗しました"; }
    jq -r '.result | "ワークツリー: \(.worktree.path // .worktree.id // "?")\n起動: \(.launch.outcome.kind // "terminal") \(.launch.outcome.handle // .agentTerminalHandle // "")"' <<<"$out"
    echo "$id を自走させました。進捗は Linear の $id と Orca のワークツリー「$name」で見られます。" ;;
esac
