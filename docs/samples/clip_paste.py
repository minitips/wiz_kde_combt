#!/usr/bin/env python3
# サンプル: クリップボードのコマンドを、貼り付けた状態のコンソールで開く
#
# combt での使い方: 種類を「スクリプト」にして「読み込む…」からこのファイルを選ぶ。
#
# 何をするか: 何かコマンドをコピーしてからボタンを押すと、Konsole の窓が開き、
# 入力行にコマンドが貼り付いた状態で止まる。
#   - Enter でそのまま実行(実行後は Enter で閉じる)
#   - 貼り付いた行はそのまま編集できる(カーソル移動・追記・削除)
#   - 行を消して q と入れて Enter、または Ctrl+C でやめる
import readline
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
    cmd = get_clipboard().strip()
    if cmd == "":
        print("クリップボードが空です。コマンドをコピーしてから押してください")
        input("(Enter で閉じる)")
        return

    print("クリップボードから貼り付けました。編集もできます。")
    print("Enter で実行 / 行を消して q + Enter でやめる / Ctrl+C でもやめられます\n")

    # 入力行にコマンドを先に仕込む(= 貼り付けた状態で止まる)
    readline.set_startup_hook(lambda: readline.insert_text(cmd))
    try:
        line = input("> ")
    except (EOFError, KeyboardInterrupt):
        print("\nやめました")
        return
    finally:
        readline.set_startup_hook(None)

    if line.strip().lower() == "q":
        print("やめました")
        return
    if line.strip() == "":
        print("実行する内容がありません")
        return

    print("$ " + line)
    subprocess.run(line, shell=True)
    input("(Enter で閉じる)")


if __name__ == "__main__":
    main()
