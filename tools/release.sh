#!/usr/bin/env bash
# リリース支援スクリプト。使い方: tools/release.sh <バージョン(例: 0.9.6)>
#
# やること(失敗したら途中で止まります):
#   1. 引数のバージョンと metadata.json の Version の一致を確認
#   2. 未コミットの変更が無い事を確認(あれば中止)
#   3. ストア用 tar を作成(pack.sh store)
#   4. push(docs/ はこれでサイトへも自動反映)
#   5. GitHub Release を作成し、バージョン付き tar と固定名 tar を添付
#
# 完了後に表示される「安定リンク」は GitHub Releases の最新版を指し続ける URL で、
# KDE Store の外部ダウンロードリンクに設定する用。
set -euo pipefail
cd "$(dirname "$0")/.."

if [ $# -ne 1 ]; then
    echo "使い方: tools/release.sh <バージョン(例: 0.9.6)>"
    exit 1
fi
VER="$1"
META_VER=$(sed -n 's/.*"Version": "\([^"]*\)".*/\1/p' metadata.json)
if [ "$VER" != "$META_VER" ]; then
    echo "エラー: 引数($VER) と metadata.json の Version($META_VER) が一致しません"
    echo "metadata.json の Version を更新してコミットしてから実行してください"
    exit 1
fi
if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "エラー: 未コミットの変更があります。コミットしてから実行してください"
    git status --short
    exit 1
fi
command -v gh >/dev/null || { echo "エラー: gh がありません(pacman -S github-cli)"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "エラー: gh が未認証です(gh auth login)"; exit 1; }

echo "== ストア用 tar を作成"
./pack.sh store
if [ ! -f "dist/wiz-command-buttons-$VER.tar.gz" ]; then
    echo "エラー: dist/wiz-command-buttons-$VER.tar.gz が作られませんでした"
    exit 1
fi

echo "== push"
git push origin main

echo "== GitHub Release を作成(タグ v$VER)"
FIXED="wiz-command-buttons.tar.gz"
cp "dist/wiz-command-buttons-$VER.tar.gz" "dist/$FIXED"
gh release create "v$VER" --title "$VER" --generate-notes \
    "dist/wiz-command-buttons-$VER.tar.gz" "dist/$FIXED"
rm -f "dist/$FIXED"

echo ""
echo "== 完了: https://github.com/minitips/wiz_kde_combt/releases/tag/v$VER"
echo "安定リンク(ストアに設定する物):"
echo "  https://github.com/minitips/wiz_kde_combt/releases/latest/download/$FIXED"
