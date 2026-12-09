#!/usr/bin/env bash
# 作業中の「観測」をコメントとして記録する。本文は標準入力から渡す。
#
# 種類 (kind):
#   decision  人が作業中に新しく決めたこと（方針・仕様の確定）
#   change    当初の決定からのズレ（スコープ変更・方針転換）
#   blocked   人の判断待ちで止まっていること
#   concern   見つけたが今は扱わない懸念（Issue にはしない。人が昇格を判断する）
#   autonomy  自走中に AI が自分で決めたこと（人が後から見直せるように残す）
#
# 使い方: echo "本文" | scripts/linear/observe.sh <THI-n|current> <kind>
source "$(dirname "$0")/_lib.sh"

target="${1:-}"; kind="${2:-}"
case "$kind" in
  decision) head="🧭 判断" ;;
  change)   head="🔀 変更" ;;
  blocked)  head="⛔ 判断待ち" ;;
  concern)  head="🗒 保留した懸念" ;;
  autonomy) head="🤖 自律判断" ;;
  *) die "kind は decision|change|blocked|concern|autonomy のいずれか: '$kind'" ;;
esac
body="$(read_body)"
[[ -n "$body" ]] || die "本文を標準入力で渡してください"

# shellcheck disable=SC2046
olinear comment add $(issue_target "$target") --body-file - >/dev/null <<MD
**${head}** — $(now_iso)

${body}
MD
echo "記録しました: $target ($kind)"
