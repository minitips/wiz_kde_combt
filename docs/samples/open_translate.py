#!/usr/bin/env python3
# サンプル: 翻訳サイト(Google 翻訳)をブラウザで開く
#
# combt での使い方: 種類を「スクリプト」にして「読み込む…」からこのファイルを選ぶ。
# タイルを押すと、既定のブラウザで翻訳が開く(コンソールは出ない)
import webbrowser

webbrowser.open("https://translate.google.co.jp/?hl=ja&sl=auto&tl=ja&op=translate")
