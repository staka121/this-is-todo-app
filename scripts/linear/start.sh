#!/usr/bin/env bash
# 着手を記録する（Backlog / Todo → In Progress）。すでに着手・完了済みなら何もしない。
# 使い方: scripts/linear/start.sh <THI-n|current>
source "$(dirname "$0")/_lib.sh"

# shellcheck disable=SC2046
issue="$(olinear issue $(issue_target "${1:-}"))"
type="$(jq -r '.issue.state.type' <<<"$issue")"
id="$(jq -r '.issue.identifier' <<<"$issue")"
case "$type" in
  triage|backlog|unstarted)
    # shellcheck disable=SC2046
    olinear status set $(issue_target "$1") --to "In Progress" >/dev/null
    echo "$id: $(jq -r '.issue.state.name' <<<"$issue") → In Progress" ;;
  *)
    echo "$id: 状態は $(jq -r '.issue.state.name' <<<"$issue") のため変更しません" ;;
esac
