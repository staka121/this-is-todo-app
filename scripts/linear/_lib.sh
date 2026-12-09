#!/usr/bin/env bash
# 観測スクリプト共通処理。直接実行しない（source して使う）。
set -euo pipefail

# --- 設定（環境変数で上書き可） -----------------------------------------
LINEAR_TEAM="${LINEAR_TEAM:-THI}"
LINEAR_WORKSPACE="${LINEAR_WORKSPACE:-52262a99-3b26-42c7-a34b-3a57ecac6f79}"
ORCA="${ORCA_CLI_COMMAND:-orca}"

die() { echo "error: $*" >&2; exit 1; }

command -v jq >/dev/null || die "jq が必要です (brew install jq)"
command -v "$ORCA" >/dev/null || die "orca CLI が見つかりません: $ORCA"

# orca linear を JSON で実行し、ok=false なら error を表示して終了する。
olinear() {
  local out
  out="$("$ORCA" linear "$@" --json 2>&1)" || true
  if ! jq -e . >/dev/null 2>&1 <<<"$out"; then
    die "orca linear $1 の出力が JSON ではありません: $out"
  fi
  if [[ "$(jq -r '.ok' <<<"$out")" != "true" ]]; then
    echo "$out" | jq '.error' >&2
    die "orca linear $1 が失敗しました"
  fi
  jq '.result' <<<"$out"
}

# 第1引数を Issue 指定に変換する。"current" ならワークツリー紐付けの Issue。
issue_target() {
  local id="${1:-}"
  [[ -n "$id" ]] || die "Issue ID（例: THI-12）か current を指定してください"
  if [[ "$id" == "current" ]]; then
    echo "--current"
  else
    echo "$id --workspace $LINEAR_WORKSPACE"
  fi
}

# 標準入力が端末でなければ本文として読む。
read_body() {
  if [[ -t 0 ]]; then echo ""; else cat; fi
}

now_iso() { date '+%Y-%m-%d %H:%M'; }
