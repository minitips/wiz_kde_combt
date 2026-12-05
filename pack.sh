#!/usr/bin/env bash
# wiz-command-buttons パッケージ作成 + インストール
#   ./pack.sh dev    : Id末尾に -dev を付けたローカル試験版を作ってインストール(正式版と並立可)
#   ./pack.sh store  : 正式Idのまま dist/wiz-command-buttons-<ver>.tar.gz を作る(ストアアップ用・変更なしで上げられる)
set -euo pipefail
cd "$(dirname "$0")"
MODE=${1:-}
VER=$(python3 -c "
import json
m = json.load(open('metadata.json', encoding='utf-8'))
print(m.get('KPlugin', {}).get('Version') or m.get('Version') or '0.1.0')")
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

case "$MODE" in
dev)
    cp -r metadata.json contents images LICENSE "$STAGE/"
    python3 - "$STAGE/metadata.json" <<'EOF'
import json, sys
p = sys.argv[1]
m = json.load(open(p, encoding="utf-8"))
kp = m["KPlugin"]
kp["Id"] = kp["Id"] + "-dev"
name = kp.get("Name", "")
if isinstance(name, dict):                       # 多言語辞書形式
    kp["Name"] = {k: (v + " (dev)" if isinstance(v, str) else v) for k, v in name.items()}
elif isinstance(name, str):
    kp["Name"] = name + " (dev)"
json.dump(m, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=4)
EOF
    mkdir -p dist-dev
    OUT="dist-dev/wiz-command-buttons-dev-$VER.tar.gz"
    (cd "$STAGE" && tar czf "/tmp/pack-out.tar.gz" metadata.json contents images LICENSE)
    mv "/tmp/pack-out.tar.gz" "$OUT"
    kpackagetool6 --type Plasma/Applet --remove "wiz.kde.combt-dev" 2>/dev/null || true
    kpackagetool6 --type Plasma/Applet --install "$OUT"
    echo "dev版インストール完了: $OUT (Id=wiz.kde.combt-dev, 正式版と並立可)"
    ;;
store)
    mkdir -p dist
    OUT="dist/wiz-command-buttons-$VER.tar.gz"
    tar czf "$OUT" metadata.json contents images LICENSE
    ID=$(python3 -c "import json;print(json.load(open('metadata.json',encoding='utf-8'))['KPlugin']['Id'])")
    [ "$ID" = "wiz.kde.combt" ] || { echo "警告: Idが $ID — ストアアップは wiz.kde.combt であるべき"; exit 1; }
    echo "ストア用パッケージ作成: $OUT (Id=公式名のまま。このファイルをそのままアップロード可)"
    ;;
*)
    echo "使い方: $0 dev|store"
    exit 1
    ;;
esac
