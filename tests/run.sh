#!/usr/bin/env bash
# テストを実行する
#   ./tests/run.sh
set -u
cd "$(dirname "$0")/.." || exit 1
status=0

echo "== Commands.js (node) =="
node tests/test_commands.js || status=1

if [ "$status" -eq 0 ]; then
    echo "== すべて合格 =="
else
    echo "== 失敗あり =="
fi
exit $status
