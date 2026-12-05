#!/usr/bin/env bash
# テストを実行する
#   ./tests/run.sh
set -u
cd "$(dirname "$0")/.." || exit 1
status=0

echo "== Commands.js (node) =="
node tests/test_commands.js || status=1

echo "== 設定UI (ConfigTest.qml) =="
# Qt は stderr が端末でないとログを journald に送るので、強制的に stderr に出す
qml_bin=$(command -v qml6 || echo /usr/lib/qt6/bin/qml)
log=$(env -u QT_LOGGING_RULES QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 \
      timeout 60 "$qml_bin" tests/ConfigTest.qml 2>&1)
printf '%s\n' "$log" | grep -E "^qml: (PASS|FAIL)"
# 試験結果以外の行(QML の警告など)があれば出す
printf '%s\n' "$log" | grep -vE "^qml: (PASS|FAIL)|^qml: (ALL PASSED|FAILED)|legacy metadata.desktop|installEventFilter|platform plugin|^qml: [0-9]+$|^$"
printf '%s\n' "$log" | grep -q "^qml: ALL PASSED" || status=1

echo "== バックアップ (BackupTest.qml) =="
# ホームフォルダを一時フォルダに差し替えて試す(本物の設定を汚さないため)
tmp_home=$(mktemp -d)
log=$(env -u QT_LOGGING_RULES HOME="$tmp_home" QML_XHR_ALLOW_FILE_READ=1 \
      QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 \
      timeout 60 "$qml_bin" tests/BackupTest.qml 2>&1)
rm -rf "$tmp_home"
printf '%s\n' "$log" | grep -E "^qml: (PASS|FAIL)"
printf '%s\n' "$log" | grep -vE "^qml: (PASS|FAIL)|^qml: (ALL PASSED|FAILED)|legacy metadata.desktop|installEventFilter|platform plugin|^qml: [0-9]+$|^$"
printf '%s\n' "$log" | grep -q "^qml: ALL PASSED" || status=1

echo "== 言語ページ (LangTest.qml) =="
log=$(env -u QT_LOGGING_RULES QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 \
      timeout 60 "$qml_bin" tests/LangTest.qml 2>&1)
printf '%s\n' "$log" | grep -E "^qml: (PASS|FAIL)"
printf '%s\n' "$log" | grep -vE "^qml: (PASS|FAIL)|^qml: (ALL PASSED|FAILED)|legacy metadata.desktop|installEventFilter|platform plugin|^qml: [0-9]+$|^$"
printf '%s\n' "$log" | grep -q "^qml: ALL PASSED" || status=1

if [ "$status" -eq 0 ]; then
    echo "== すべて合格 =="
else
    echo "== 失敗あり =="
fi
exit $status
