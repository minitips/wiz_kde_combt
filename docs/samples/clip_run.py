#!/usr/bin/env python3
# サンプル: クリップボードの中身を確認・編集してから、コマンドとして実行する
#
# combt での使い方: このファイルを ~/wiz_combt_scripts に置き、
# 設定の 📄 ボタンから選ぶ(内容に Konsole で実行するコマンドが入る)。
#
# 何をするか: テキストをコピーしてからボタンを押すと、窓が開いて
#   1. クリップボードの中身を見せる
#   2. そのまま実行 / 編集して実行 / 中止 を選べる
# 「ターミナルに貼り付ける前に一度目で確認してから実行したい」という使い方に。

import subprocess


def get_clipboard():
    # KDE のクリップボード(klipper)から取得。ダメなら wl-paste を試す
    for cmd in (
        ["qdbus6", "org.kde.klipper", "/klipper", "getClipboardContents"],
        ["wl-paste"],
    ):
        try:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
            if r.returncode == 0:
                return r.stdout
        except (OSError, subprocess.TimeoutExpired):
            pass
    return ""


def main():
    text = get_clipboard()
    print("--- クリップボードの中身 ---")
    print(text if text.strip() else "(空)")
    print("--------------------------")

    # Enter のみ = そのまま実行。何か書けば書いた内容を実行。q = 中止
    cmd = input("この内容を実行する? [Enter=そのまま / 編集して入力 / q=中止]: ").strip()
    if cmd.lower() == "q":
        print("中止しました")
        return
    if cmd == "":
        cmd = text.strip()
    if cmd == "":
        print("実行する内容がありません")
        return

    print("$ " + cmd)
    subprocess.run(cmd, shell=True)
    input("(Enter で窓を閉じる)")


if __name__ == "__main__":
    main()
