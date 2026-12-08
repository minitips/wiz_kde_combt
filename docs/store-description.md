# KDE Store 登録メモ(ドラフトと手順)

**公開済み URL: https://store.kde.org/p/2383452**(opendesktop.org/p/2383452 と同じページ)

登録日は未定。このファイルは store.kde.org の登録画面にそのまま貼れるドラフトを含む。

## 登録手順チェックリスト

1. KDE Identity アカウントを作成: https://identity.kde.org (メール認証あり)
2. https://store.kde.org を KDE Identity でログイン
3. ユーザーメニュー →「Add Product」
4. カテゴリ: **Plasma Widgets**(Plasma 6 系の分類)を選ぶ
5. Product name: `wiz Command Buttons`
6. Description: 下のドラフトを貼る(日本語+英語を1ページにまとめてOK)
7. License: **GPL-2.0+** を選択
8. Tags: 下のタグ一覧を入力
9. **Download file**: `dist/wiz-command-buttons-0.1.0.tar.gz` をアップロード
   (検証済み: kpackagetool6 で空環境へのインストール成功。バージョンを上げたら再作成すること)
10. Screenshots: `pic/main.png`(ウィジェット表示)+ `pic/config.png`(設定画面)
11. ソースコード URL: https://github.com/minitips/wiz_kde_combt
12. 公開 → Plasma の「新規入手」で検索してヒットするか確認(反映に時間差がある場合あり)

## Description(日本語)

ターミナルコマンドをタイル型ボタンに登録して、ワンクリックで実行する Plasma 6 ウィジェット。

### 特徴
- **3種類のコマンドタイプ**: コマンド(bash)/ .desktop(kioclient で起動)/ スクリプト(.py を Konsole の窓で実行)
- **アプリ検索**: インストール済みアプリを名前・コマンドの一部で探し、選ぶと `exec` 付きのコマンドが入力される
- **スクリプトタイプ**: .py を「読み込む…」やドラッグ&ドロップで取り込んで管理(編集も行から)。対話型のスクリプトで待機状態も作れる
- **敷き詰めタイル**: ウィジェットの幅を指定した列数で割って並べ、あふれた分は下段へ。縦はスクロール
- **ボタンごとの色設定**: KDE 標準カラーピッカー(透明で既定の見た目に戻る)
- **簡易エディター**: .desktop など複数行の内容をダイアログで編集
- **バックアップ**: JSON の書き出し/読み込み、周期バックアップ(間隔・時刻・世代数)、変更時の自動上書き
- **複数枚設置OK**: インスタンスごとに独立したボタン一覧

### 使い方
1. ウィジェットを配置(デスクトップはタイル表示、パネルはアイコン)
2. 右クリック → 設定 →「ボタンを追加」→ 名前・種類・内容を入力
3. タイルをクリックで実行

### 動作環境
KDE Plasma 6.x(6.8.2 で動作確認)/ bash(必須)/ kioclient(.desktop 種類のみ)

## Description(English)

A Plasma 6 widget that registers terminal commands as tile buttons and runs them with one click.

### Features
- **3 command types**: Command (bash) / .desktop (launched via kioclient) / Script (runs .py in a Konsole window)
- **App search**: find installed apps by part of the name or command; picking one inserts the command with `exec`
- **Script type**: load .py files with a picker or drag & drop; managed in one folder and editable from the row. Interactive scripts can wait for you
- **Tiling layout**: your column count divides the widget width; overflow wraps to the next row; scroll vertically
- **Per-button color**: KDE color picker (transparent = default look)
- **Mini editor**: edit multi-line content such as .desktop entries in a dialog
- **Backup**: JSON export/import, cyclic backup (interval, time, generations), auto-export on change
- **Multiple instances**, each with its own button list

### Usage
1. Place the widget (tiles on the desktop, icon on the panel)
2. Right-click → Configure → Add button → name, type, content
3. Click a tile to run

### Requirements
KDE Plasma 6.x (tested on 6.8.2) / bash (required) / kioclient (only for the .desktop type)

## Tags

`command` `terminal` `launcher` `buttons` `tiles` `ランチャー` `コマンド` `kommando`
