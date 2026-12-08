#!/usr/bin/env python3
# サンプル: 分数を入れると、その分後に通知する
#
# combt での使い方: このファイルを ~/wiz_combt_scripts に置き、
# 設定の 📄 ボタンから選ぶ(内容に Konsole で実行するコマンドが入る)。
#
# 何をするか: 分数と内容を入れると、窓がカウントダウンを表示しながら待機し、
# 時間になったらデスクトップに通知を出す。「ウィジェットは実行したら終わり」
# でできない「待機状態」の見本。窓を閉じればタイマーも止まる。

import subprocess
import time


def main():
    mins = input("何分後に通知する? (例: 3): ").strip()
    if not mins.isdigit() or int(mins) < 1:
        print("1 以上の数字を入れてください")
        return
    msg = input("通知の内容 (例: 休憩): ").strip() or "時間です"

    total = int(mins) * 60
    print(f"{mins} 分待ちます(この窓を閉じると止まります)")
    for rest in range(total, 0, -1):
        print(f"\r残り {rest // 60:02d}:{rest % 60:02d} ", end="", flush=True)
        time.sleep(1)
    print()

    subprocess.run(["notify-send", "-u", "critical", "wiz スクリプト", f"{msg} の時間です"])
    input("通知を出しました(Enter で閉じる)")


if __name__ == "__main__":
    main()
