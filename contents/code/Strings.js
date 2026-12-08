.pragma library

// UI 文字列の辞書(ja / en)と言語の解決。KDE 標準 i18n の代わりに使う自前方式。
// 設定の language(auto/jp/us)と OS のロケールから表示言語を決め、tr() で引く。
// docs/i18n-memo.md の設計メモどおり: 未対応の OS 言語は English にフォールバックする

var catalog = {
    ja: {
        catButtons: "ボタン",
        catBackup: "バックアップ",
        catLanguage: "言語",
        setN: "セット %1",
        editSetLabel: "編集するセット:",
        setEditNote: "この下の項目は、選択したセットを編集します。表示するセットの切り替えはウィジェットの右クリックメニューからもできます",
        appTip: "インストール済みアプリを検索して、exec を付けたコマンドを内容に入れる",
        appDialogTitle: "アプリを検索",
        appSearchPh: "名前・コマンドの一部で絞り込み",
        appSearchEmpty: "該当するアプリがありません",
        typeScript: "スクリプト",
        loadBtn: "読み込む…",
        loadTip: "スクリプトファイル(.py)を選んで取り込む(ドロップでも読み込めます)",
        scriptNotPy: ".py 以外のファイルは読み込めません",
        scriptFail: "スクリプトを読み込めませんでした: %1",
        tooltipMain: "wiz コマンドボタン",
        tooltipSub: "登録したコマンドを実行",
        noButtons: "ボタンがありません。設定で追加してください",
        contentUnset: "内容が未設定です",
        errParse: "設定の内容を読めません: %1",
        errNotList: "設定の内容が一覧になっていません",
        columnsLabel: "列数(横に並べる個数):",
        namePh: "名前",
        colorTip: "ボタンに掛ける色。透明にすると既定の見た目",
        cmdPh: "コマンド (例: dolphin &)",
        typeCommand: "コマンド",
        typeDesktop: ".desktop",
        editContent: "内容を編集…",
        contentUnsetShort: "(未設定)",
        deleteTip: "削除",
        addBtn: "ボタンを追加",
        exportBtnJson: "JSONを書き出す",
        editorTitle: "内容を編集 (%1)",
        editorPlaceholder: ".desktop の内容を書きます\n例:\n[Desktop Entry]\nType=Application\nName=メモ\nExec=kwrite",
        saveBtn: "保存",
        cancelBtn: "キャンセル",
        generalFooter: "「コマンド」は bash で実行します。アプリの起動は、虫眼鏡で挿入される「exec アプリ名」の形が確実です(& を付けると環境によっては起動直後に窓が閉じる事があります)。「スクリプト」は管理フォルダ(wiz_combt_scripts)の .py を Konsole の窓で実行します(窓の中で対話できます)。「.desktop」は kioclient で起動します。ボタンの内容は「JSONを書き出す」で ~/wiz_combt_buttons.json に保存できます",
        backupIntro: "ボタンの定義(名前・種類・色・内容)をホームフォルダの JSON に書き出したり、書き出したものから戻したりできます",
        autoExportCb: "変更したら自動で書き出す(~/wiz_combt_buttons.json に上書き)",
        cycleCb: "周期でバックアップする(日時の付いたファイルを世代管理)",
        cycleInterval: "間隔:",
        cycleDaysTime: "日ごと 時刻:",
        cycleGenerations: "世代数:",
        cycleDesc: "周期は「最後の周期バックアップの翌日から指定日数後の、指定した時刻」に取ります。指定時刻に PC が止まっていても、ウィジェットが 5 分おき(起動直後にも)確認して、時刻を過ぎていれば起動してすぐ取ります。世代数を超えた古いファイルは自動で消します",
        exportBtnBackup: "書き出す(~/wiz_combt_buttons.json)",
        importBtn: "書き出したものから読み込む",
        exportOk: "書き出しました: ~/wiz_combt_buttons.json(日時付きの控えも作成)",
        exportFail: "書き出せませんでした: %1",
        importFail: "読み込めませんでした: %1",
        importBad: "読み込み先の内容に問題があります: %1",
        importEmpty: "読み込み先にボタンがありません",
        importOk: "%1 件のボタンを読み込みました。OK・適用で保存されます",
        backupFooter: "書き出すたびに、日時付きの控え(wiz_combt_buttons_日時.json)もホームフォルダに作ります。読み込みは ~/wiz_combt_buttons.json から行います",
        langDesc: "ウィジェットの表示言語です。OS の言語が対応外のときは English になります。左メニューの表示にも反映されます(適用後)",
        languageLabel: "言語:",
        langAuto: "自動(システムに従う)",
        langJa: "日本語",
        langUs: "English",
        langNote: "既定の「自動」は OS の言語に従い、対応外の言語では English になります。ここで us / jp を選ぶと OS の言語に関係なく固定されます。設定はウィジェットごとに保存されます(左メニューの表示は「適用」後に切り替わります)"
    },
    en: {
        catButtons: "Buttons",
        catBackup: "Backup",
        catLanguage: "Language",
        setN: "Set %1",
        editSetLabel: "Edit set:",
        setEditNote: "The fields below edit the selected set. You can also switch the visible set from the widget's right-click menu.",
        appTip: "Search installed apps and insert the command with exec",
        appDialogTitle: "Find installed apps",
        appSearchPh: "Filter by part of the name or command",
        appSearchEmpty: "No matching apps",
        typeScript: "Script",
        loadBtn: "Load a file…",
        loadTip: "Pick a .py file to load (dropping one here works too)",
        scriptNotPy: "Only .py files can be loaded",
        scriptFail: "Failed to load the script: %1",
        tooltipMain: "wiz Command Buttons",
        tooltipSub: "Run registered commands",
        noButtons: "No buttons. Add them in Configure.",
        contentUnset: "No content set",
        errParse: "Failed to read the configuration: %1",
        errNotList: "The configuration is not a list",
        columnsLabel: "Columns per row:",
        namePh: "Name",
        colorTip: "Tint for the button. Transparent restores the default look",
        cmdPh: "Command (e.g. dolphin &)",
        typeCommand: "Command",
        typeDesktop: ".desktop",
        editContent: "Edit content…",
        contentUnsetShort: "(not set)",
        deleteTip: "Delete",
        addBtn: "Add a button",
        exportBtnJson: "Export JSON",
        editorTitle: "Edit content (%1)",
        editorPlaceholder: "Write the .desktop content here\nExample:\n[Desktop Entry]\nType=Application\nName=Memo\nExec=kwrite",
        saveBtn: "Save",
        cancelBtn: "Cancel",
        generalFooter: "「Command」runs in bash. For launching apps, the 「exec appname」 form inserted by the magnifier is the most reliable (with &, some environments close the window right after it starts). 「Script」runs a .py from the managed folder (wiz_combt_scripts) in a Konsole window, where it can interact with you. 「.desktop」is launched via kioclient. Export the button definitions to ~/wiz_combt_buttons.json with 「Export JSON」.",
        backupIntro: "Export the button definitions (name, type, color, content) to a JSON file in your home folder, and restore them from it.",
        autoExportCb: "Auto-export on change (overwrite ~/wiz_combt_buttons.json)",
        cycleCb: "Cyclic backup (timestamped files, kept by generation)",
        cycleInterval: "Interval:",
        cycleDaysTime: "day(s) at",
        cycleGenerations: "Generations:",
        cycleDesc: "The cycle runs at the scheduled time = the date of the last cyclic backup + the interval, at the time set here. The widget checks every 5 minutes (also right after startup), so if the PC was off at the scheduled time the backup is taken as soon as possible. Older files beyond the generation count are removed automatically.",
        exportBtnBackup: "Export (~/wiz_combt_buttons.json)",
        importBtn: "Import from the exported file",
        exportOk: "Exported: ~/wiz_combt_buttons.json (a timestamped copy was also created)",
        exportFail: "Export failed: %1",
        importFail: "Import failed: %1",
        importBad: "The exported file has a problem: %1",
        importEmpty: "No buttons in the exported file",
        importOk: "Imported %1 button(s). OK/Apply saves them.",
        backupFooter: "Each export also creates a timestamped copy (wiz_combt_buttons_<date-time>.json) in your home folder. Import reads ~/wiz_combt_buttons.json.",
        langDesc: "Display language of the widget. Unsupported OS languages fall back to English. The left menu also follows this setting (after Apply).",
        languageLabel: "Language:",
        langAuto: "Auto (follow the system)",
        langJa: "Japanese",
        langUs: "English",
        langNote: "The default 「Auto」 follows the OS language and falls back to English for unsupported languages. Choosing us / jp fixes the language regardless of the OS. The setting is stored per widget instance (the left menu switches after Apply)."
    }
};

// 設定値(auto/jp/us)と OS のロケール名から、表示言語(ja/en)を決める。
// auto は OS の言語に従い、対応外の言語は English にフォールバックする(設計メモどおり)
function resolveLang(setting, localeName) {
    if (setting === "us") {
        return "en";
    }
    if (setting === "jp") {
        return "ja";
    }
    return String(localeName || "").toLowerCase().indexOf("ja") === 0 ? "ja" : "en";
}

// 設定値を言語ページの選択肢の位置に直す(未知の値は auto 扱い)
function langIndex(setting) {
    if (setting === "jp") {
        return 1;
    }
    if (setting === "us") {
        return 2;
    }
    return 0;
}

// 文字列を引く。arguments[2] 以降が %1, %2 … に入る。鍵がどの言語にも無いときは鍵そのものを返す
function tr(lang, key) {
    var table = catalog[lang] || catalog.en;
    var s = table[key] !== undefined ? table[key] : catalog.en[key];
    if (s === undefined) {
        return key;
    }
    for (var i = 2; i < arguments.length; i++) {
        s = s.replace("%" + (i - 1), arguments[i]);
    }
    return s;
}
