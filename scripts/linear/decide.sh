#!/usr/bin/env bash
# 人が下した「意思決定」を 1 件の Issue として記録し、/goal で自走するための完了判定を用意する。
# Issue を作ってよいのはこのスクリプトだけ。通常は decide スキル（grill-with-docs）の最後に呼ばれる。
#
# 使い方:
#   scripts/linear/decide.sh "<決めたこと>" --why "<理由>" \
#       --check "<完了を判定するコマンド>" [--check ...] \
#       [--may "<AI が自分で決めてよいこと>"]... [--ask "<止めて人に返すこと>"]... \
#       [--label Feature|Bug|Improvement] [--start] [--project <名前>] [--no-goal] [--dry-run]
#   標準入力に補足（背景・用語・関連 ADR）を渡せる。
#
# --check は「終了コード 0 なら満たした」と言えるシェルコマンド。1 つ以上必須。
# 検証できない決定は自走させない（--no-goal を付けて人が進める）。
source "$(dirname "$0")/_lib.sh"

title="${1:-}"; shift || true
dry=0
[[ -n "$title" ]] || die "決めたこと（タイトル）を指定してください"
why="" ; label="" ; state="Todo" ; project="" ; goal=1
checks=() ; mays=() ; asks=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --why) why="$2"; shift 2 ;;
    --check) checks+=("$2"); shift 2 ;;
    --may) mays+=("$2"); shift 2 ;;
    --ask) asks+=("$2"); shift 2 ;;
    --label) label="$2"; shift 2 ;;
    --start) state="In Progress"; shift ;;
    --project) project="$2"; shift 2 ;;
    --no-goal) goal=0; shift ;;
    --dry-run) dry=1; shift ;;
    *) die "不明なオプション: $1" ;;
  esac
done
[[ -n "$why" ]] || die "--why（なぜそう決めたか）は必須です。理由のない決定は記録しません"
if [[ $goal -eq 1 && ${#checks[@]} -eq 0 ]]; then
  die "--check が 1 つもありません。検証できない決定は自走させません（人が進めるなら --no-goal）"
fi
extra="$(read_body)"

bullets() { local x; for x in "$@"; do printf -- '- %s\n' "$x"; done; }

# 完了判定スクリプトを生成し、改ざん検知用のハッシュを Issue に残す。
check_src=""
if [[ $goal -eq 1 ]]; then
  check_src="$(
    echo '#!/usr/bin/env bash'
    echo '# 完了判定。decide.sh が生成した。自走中に書き換えてはならない（check.sh がハッシュで検知する）。'
    echo 'set -u'
    echo 'cd "$(git rev-parse --show-toplevel)" || exit 1'
    echo 'fail=0'
    for c in "${checks[@]}"; do
      printf 'echo "▶ %s"\n' "${c//\"/\\\"}"
      printf 'if ( %s ); then echo "  ✓ pass"; else echo "  ✗ fail"; fail=1; fi\n' "$c"
    done
    echo 'exit $fail'
  )"
  check_hash="$(printf '%s\n' "$check_src" | shasum -a 256 | cut -d' ' -f1)"
fi

body="$(cat <<MD
## 決めたこと
${title}

## なぜ
${why}

## 完了の条件
$(if [[ $goal -eq 1 ]]; then bullets "${checks[@]/#/\`}" | sed 's/$/`/'; else echo "（人が判断する。自走対象外）"; fi)

## 自走の範囲
**AI が自分で決めてよいこと**
$(if [[ ${#mays[@]} -gt 0 ]]; then bullets "${mays[@]}"; else echo "- 上の完了条件と「止めて人に返すこと」に触れない実装上の判断すべて"; fi)

**止めて人に返すこと**
$(if [[ ${#asks[@]} -gt 0 ]]; then bullets "${asks[@]}"; else echo "- 「決めたこと」「完了の条件」を変えないと進めない場合"; fi)
${extra:+
## 補足
${extra}
}
---
_記録: $(now_iso) / decide.sh${check_hash:+ / check-sha256: ${check_hash}}_
MD
)"

if [[ $dry -eq 1 ]]; then
  printf '%s\n\n===== goals/<ID>/check.sh =====\n%s\n' "$body" "$check_src"
  exit 0
fi

args=(create --team "$LINEAR_TEAM" --workspace "$LINEAR_WORKSPACE" --title "$title" --state "$state" --assignee me --body-file -)
[[ -n "$label" ]] && args+=(--label "$label")
[[ -n "$project" ]] && args+=(--project "$project")

result="$(olinear "${args[@]}" <<<"$body")"
id="$(jq -r '(.issue // .) | .identifier' <<<"$result")"
url="$(jq -r '(.issue // .) | .url' <<<"$result")"
[[ -n "$id" && "$id" != "null" ]] || die "作成結果から Issue ID を取得できませんでした: $result"

if [[ $goal -eq 1 ]]; then
  dir="$(git rev-parse --show-toplevel)/goals/$id"
  mkdir -p "$dir"
  printf '%s\n' "$check_src" > "$dir/check.sh"
  chmod +x "$dir/check.sh"
fi

printf '%s\t%s\n' "$id" "$url"
[[ $goal -eq 1 ]] && echo "次: scripts/linear/goal.sh $id   # /goal の条件文を表示"
exit 0
