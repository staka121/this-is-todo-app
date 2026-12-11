#!/usr/bin/env bash
# Betterleaks で秘密情報の混入を検査する。
#
#   scan.sh --staged          ステージ済みの追加行（pre-commit フックが使う）
#   scan.sh --range A..B      コミット範囲の追加行（finish.sh --ship が push 前に使う）
#   scan.sh --history         全履歴
#
# betterleaks がローカルにあればそれを、無ければ Docker イメージを使う。
# どちらも無ければ失敗する（CI でも同じ検査が走る）。
set -euo pipefail

# CI（.github/workflows/betterleaks.yml）と同じ版に揃える。
IMAGE="ghcr.io/betterleaks/betterleaks:v1.10.1@sha256:f345c1ac502abc51ec334c3d815ad18a79fb1509555fc4496b2cb88e760681b3"

mode="${1:-}"
cd "$(git rev-parse --show-toplevel)"

# 標準入力のテキストを検査する。
scan_stdin() {
  if command -v betterleaks >/dev/null; then
    betterleaks stdin --redact --no-banner
  elif command -v docker >/dev/null && docker info >/dev/null 2>&1; then
    docker run --rm -i "$IMAGE" stdin --redact --no-banner
  else
    echo "error: betterleaks も Docker も使えません (brew install betterleaks)" >&2
    return 1
  fi
}

# 差分のうち追加行だけを取り出す（消した行で誤検知しないため）。
added_lines() { grep -E '^\+' | grep -v -E '^\+\+\+ ' || true; }

case "$mode" in
  --staged)
    git diff --cached --no-ext-diff --no-textconv --no-color -U0 | added_lines | scan_stdin
    ;;
  --range)
    range="${2:?--range には A..B を指定してください}"
    git log -p --no-ext-diff --no-textconv --no-color -U0 --format= "$range" | added_lines | scan_stdin
    ;;
  --history)
    git log -p --all --no-ext-diff --no-textconv --no-color -U0 --format=%B | scan_stdin
    ;;
  *)
    echo "usage: scan.sh --staged | --range A..B | --history" >&2
    exit 2
    ;;
esac
