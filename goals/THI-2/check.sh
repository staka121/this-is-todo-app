#!/usr/bin/env bash
# 完了判定。decide.sh が生成した。自走中に書き換えてはならない（check.sh がハッシュで検知する）。
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0
echo "▶ echo \"c961ec3859ddb5ba15cf2dc0a8199959e8c1d45dfbaf9f4280a194d942578774  e2e/todo-add-list-persist.spec.ts\" | shasum -a 256 -c"
if ( echo "c961ec3859ddb5ba15cf2dc0a8199959e8c1d45dfbaf9f4280a194d942578774  e2e/todo-add-list-persist.spec.ts" | shasum -a 256 -c ); then echo "  ✓ pass"; else echo "  ✗ fail"; fail=1; fi
echo "▶ npm run build"
if ( npm run build ); then echo "  ✓ pass"; else echo "  ✗ fail"; fail=1; fi
echo "▶ npx playwright test e2e/todo-add-list-persist.spec.ts"
if ( npx playwright test e2e/todo-add-list-persist.spec.ts ); then echo "  ✓ pass"; else echo "  ✗ fail"; fail=1; fi
exit $fail
