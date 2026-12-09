#!/usr/bin/env bash
# 「なぜそうしたか」の履歴を docs/adr/ に ADR として起こす（Linear ではなくリポジトリに残す）。
# 使い方: scripts/linear/adr.sh "<タイトル>" [THI-n]
set -euo pipefail
root="$(git rev-parse --show-toplevel)"
dir="$root/docs/adr"
title="${1:?タイトルを指定してください}"; issue="${2:-}"

last="$(find "$dir" -name '[0-9][0-9][0-9][0-9]-*.md' 2>/dev/null | sed 's#.*/##' | sort | tail -1 | cut -c1-4)"
num="$(printf '%04d' $((10#${last:-0} + 1)))"
slug="$(echo "$title" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')"
file="$dir/${num}-${slug:-decision}.md"

cat > "$file" <<MD
# ${num}. ${title}

- 日付: $(date +%Y-%m-%d)
- 状態: 採用
- 関連: ${issue:-なし}

## 背景

## 決定

## 結果（トレードオフ）
MD
echo "${file#"$root"/}"
