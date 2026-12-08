#!/usr/bin/env python3
# サンプル: よく開くサイトの一覧から選んで、既定のブラウザで開く
#
# combt での使い方: このファイルを ~/wiz_combt_scripts に置き、
# 設定の 📄 ボタンから選ぶ(内容に Konsole で実行するコマンドが入る)。
#
# 何をするか: 窓が開いて番号付きの一覧が出るので、番号を入れるとブラウザで開く。
# 下の SITES 一覧を好きに書き換える(追加・削除・並べ替え自由)。
# 「1つのボタンに複数の行先を持たせる」拡張の例。

import webbrowser

# ここを好きに書き換える(表示名, アドレス)
SITES = [
    ("KDE Store", "https://store.kde.org"),
    ("Arch Wiki", "https://wiki.archlinux.org"),
    ("GitHub", "https://github.com"),
]


def main():
    for i, (name, url) in enumerate(SITES, start=1):
        print(f"{i}. {name}  ({url})")
    print("q. やめる")

    choice = input("番号を入力: ").strip()
    if choice.lower() == "q":
        return
    if not choice.isdigit() or not (1 <= int(choice) <= len(SITES)):
        print("番号が正しくありません")
        return

    name, url = SITES[int(choice) - 1]
    webbrowser.open(url)
    print(f"{name} を開きました")


if __name__ == "__main__":
    main()
