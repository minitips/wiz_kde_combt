#!/usr/bin/env python3
# サンプル: クリップボードのテキストを整形して、クリップボードに戻す
#
# combt での使い方: このファイルを ~/wiz_combt_scripts に置き、
# 設定の 📄 ボタンから選ぶ(内容に Konsole で実行するコマンドが入る)。
#
# 何をするか: コピーしたテキストの 余分な空白・全角空白・行末の空白・連続する空行 を
# 整えて、確認してからクリップボードへ戻す。Web や PDF からコピーした文字を
# メモに貼る前の下ごしらえに。tidy() の中を書き換えれば、自分の整形ルールにできる。

import re
import subprocess


def get_clipboard():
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


def set_clipboard(text):
    for cmd in (
        ["qdbus6", "org.kde.klipper", "/klipper", "setClipboardContents", text],
    ):
        try:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
            if r.returncode == 0:
                return True
        except (OSError, subprocess.TimeoutExpired):
            pass
    return False


def tidy(s):
    # 整形ルール。ここを書き換えるのがこのサンプルの使い方
    s = s.replace("\u3000", " ")                              # 全角空白 → 半角
    s = "\n".join(line.rstrip() for line in s.splitlines())   # 行末の空白を削る
    s = re.sub(r"\n{3,}", "\n\n", s)                          # 空行の連続を1行に
    return s.strip()


def main():
    text = get_clipboard()
    if not text.strip():
        print("クリップボードが空です")
        return

    fixed = tidy(text)
    print("--- 整形後の見本 ---")
    print(fixed[:400] + ("…" if len(fixed) > 400 else ""))
    print("--------------------")

    ans = input("この内容でクリップボードへ戻す? [y/Enter=はい / n=やめる]: ").strip().lower()
    if ans not in ("", "y", "yes"):
        print("中止しました")
        return
    if set_clipboard(fixed):
        print("クリップボードを差し替えました")
    else:
        print("クリップボードへ書けませんでした")


if __name__ == "__main__":
    main()
