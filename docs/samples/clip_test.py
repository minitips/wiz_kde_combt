#!/usr/bin/env python3
# サンプル: コンソールを開いて、クリップボードの値を表示する
#
# combt での使い方: 種類を「スクリプト」にして「読み込む…」からこのファイルを選ぶ。
# タイルを押すと Konsole の窓が開き、クリップボードの中身とテストワードが出る。
# 何か文字をコピーしてから押すと、その値がそのまま出る(確認用)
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
    text = get_clipboard().strip()
    print("--- クリップボードの値 ---")
    print(text if text else "(空)")
    print("------------------------")
    print("テストワード: WIZ-OK")   # この行が出ればスクリプトの実行成功
    input("(Enter で閉じる)")


if __name__ == "__main__":
    main()
