.pragma library

// ボタン定義の読み書きと、実行エンジンへ渡す文字列の組み立て。
// ボタンは { label, type, content } の構造化データで、JSON として設定や書き出しに使う
//   type: "command" … content を bash で実行する
//   type: "desktop" … content を .desktop ファイルとして kioclient で起動する
// Plasma に依存しないので tests/ で単体試験できる

// 状況表示に出す出力の長さの上限(文字数)
var maxSummary = 160;

// コマンドの種類。設定UIの選択肢と実行方法の対応はこれが唯一の情報源
var types = [
    { id: "command", name: "コマンド" },
    { id: "desktop", name: ".desktop" },
    { id: "script", name: "スクリプト" }
];

// type の id から設定UIの選択肢の位置を取る(未知の type は command 扱い)
function typeIndex(type) {
    for (var i = 0; i < types.length; i++) {
        if (types[i].id === type) {
            return i;
        }
    }
    return 0;
}

function typeName(type) {
    return types[typeIndex(type)].name;
}

// セット数(右クリックメニューから切り替える固定セットの数)
var setCount = 5;

// ボタンの生リストを正規化する(鍵の順序を固定して、保存形式のブレを防ぐ)
function normalizeButtons(list) {
    var buttons = [];
    for (var i = 0; i < list.length; i++) {
        var b = list[i];
        if (b === null || typeof b !== "object") {
            continue;
        }
        var content = "";
        if (typeof b.content === "string") {
            content = b.content;
        } else if (typeof b.command === "string") {
            // 旧形式からの引き継ぎ
            content = b.command;
        }
        // 知らない種類はコマンドに倒す
        var type = "command";
        for (var t = 0; t < types.length; t++) {
            if (types[t].id === b.type) {
                type = b.type;
            }
        }
        // 旧「ネイティブ実行」は、exec を付けたコマンドに移行する
        if (b.type === "native" && content.trim() !== "") {
            content = "exec " + content.replace(/\s*\n\s*/g, " ").trim();
        }
        buttons.push({
            label: typeof b.label === "string" ? b.label : "",
            type: type,
            color: typeof b.color === "string" ? b.color : "",
            content: content
        });
    }
    return buttons;
}

// 設定の buttons(JSON文字列)をボタン一覧にする。
// 戻り値は { buttons: [...], errorId, errorDetail }。
// errorId: ""(正常) / "parseFailed"(JSONが壊れている) / "notList"(一覧ではない)。
// 文言は言語によって変わるため、ここでは言語に中立な識別子だけを返す。
// 内容が空のボタンも、設定画面で編集中のものを消さないためにそのまま残す
function parseButtons(json) {
    var list;
    try {
        list = JSON.parse(json);
    } catch (e) {
        return { buttons: [], errorId: "parseFailed", errorDetail: e.message };
    }
    if (!Array.isArray(list)) {
        return { buttons: [], errorId: "notList", errorDetail: "" };
    }
    return { buttons: normalizeButtons(list), errorId: "", errorDetail: "" };
}

// ボタン一覧を設定や書き出しに使うJSON文字列にする
function serializeButtons(buttons) {
    return JSON.stringify(buttons);
}

// ===== セット(active + 固定5セット)の読み書き =====

// sets 構造(JSON文字列)または旧 buttons(JSON文字列)を正規化して読む。
// 戻り値: { active: 0-4, sets: [[buttons]x5], errorId, errorDetail }
// - 新形式: {"active":n,"sets":[[...],[...],...]}(sets は setCount 本に満たなければ伸ばす)
// - 旧形式: ボタン配列そのもの、または旧 buttons の値 → セット1 へ移行(残りは空)
// - 新形式が壊れていて旧値が読める場合は旧値で復旧する(二重壊れのときだけ errorId が入る)
function parseSets(json, legacyButtonsJson) {
    var data = null;
    if (json !== undefined && json !== null && String(json).trim() !== "") {
        try {
            data = JSON.parse(json);
        } catch (e) {
            data = null;
        }
    }
    if (data !== null && typeof data === "object" && !Array.isArray(data) && Array.isArray(data.sets)) {
        var sets = [];
        for (var i = 0; i < setCount; i++) {
            var arr = Array.isArray(data.sets[i]) ? data.sets[i] : [];
            sets.push(normalizeButtons(arr));
        }
        var active = typeof data.active === "number" && data.active >= 0 && data.active < setCount
            ? Math.floor(data.active) : 0;
        return { active: active, sets: sets, errorId: "", errorDetail: "" };
    }
    // 旧形式: ボタン配列そのもの、または旧 buttons 値をセット1へ移行する
    var legacyJson = Array.isArray(data) ? JSON.stringify(data) : (legacyButtonsJson || "[]");
    var legacy = parseButtons(legacyJson);
    var migrated = [];
    for (var j = 0; j < setCount; j++) {
        migrated.push(j === 0 ? legacy.buttons : []);
    }
    return { active: 0, sets: migrated, errorId: legacy.errorId, errorDetail: legacy.errorDetail };
}

// sets 構造を保存・書き出し用のJSON文字列にする
function serializeSets(active, sets) {
    return JSON.stringify({ active: active, sets: sets });
}

// ===== インストール済みアプリ検索(exec 用) =====

// インストール済みアプリ(.desktop)を列挙するシェルコマンド。
// 出力は 1行=「デスクトップファイルのパス \t 項目名 \t 値」の TSV。
// -m1 を付けるとファイルごとに最初の1行(Name など)しか取れず Exec を取りこぼすため、全項行を取る
function scanAppsCommand() {
    return "grep -H -E '^(Name|Exec|NoDisplay)=' "
        + "'/usr/share/applications'/*.desktop '/usr/local/share/applications'/*.desktop "
        + "'$HOME/.local/share/applications'/*.desktop 2>/dev/null "
        + "| sed -E 's#(/[^:]+\\.desktop):([A-Za-z]+)=#\\1\\t\\2\\t#'";
}

// .desktop の Exec= 行から実行コマンドを組み立てる(フィールドコード %f 等を取り除く)
function cleanExec(execLine) {
    var s = String(execLine || "");
    s = s.replace(/%[a-zA-Z]/g, "");
    s = s.replace(/\s+/g, " ").trim();
    return s;
}

// アプリ検索で選んだアプリ(Exec= の行)から、ボタンの内容を作る。
// exec を付けるので、シェルがそのアプリに置き換わって起動する
function appCommand(execLine) {
    return "exec " + cleanExec(execLine);
}

// ===== スクリプト読み込み(アプリ検索のスクリプト版) =====

// ユーザーが管理するスクリプト置き場。ここに置いた .py をボタンから実行できる
var scriptDir = "$HOME/wiz_combt_scripts";

// スクリプト置き場の .py を列挙するシェルコマンド。出力は「パス \t ファイル名」の TSV
function scanScriptsCommand() {
    return "find \"" + scriptDir + "\" -maxdepth 1 -type f -name '*.py' -printf '%p\\t%f\\n' 2>/dev/null | sort";
}

// スキャン結果(TSV)をスクリプト一覧にする。各要素は { name, path }。name は
// 拡張子を除いたファイル名(表示とボタン名の既定に使う)。name 順にソートして返す
function parseScriptList(stdout) {
    var scripts = [];
    var lines = String(stdout || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var parts = lines[i].split("\t");
        if (parts.length < 2 || parts[0] === "" || parts[parts.length - 1] === "") {
            continue;
        }
        var path = parts[0];
        var file = parts[parts.length - 1];
        scripts.push({ name: file.replace(/\.py$/i, ""), path: path });
    }
    scripts.sort(function(x, y) {
        return x.name < y.name ? -1 : x.name > y.name ? 1 : 0;
    });
    return scripts;
}

// スクリプトを実行するコマンド。対話(貼り付けて確認して実行、など)に使えるよう
// Konsole の窓の中で動かす。末尾に & を付けない: 殻になる bash がすぐ終わると
// 環境によっては窓が起動直後に強制終了するため。konsole 自体が子として走る形が確実
// パスは $HOME を含む書き方でも届くよう二重引用符で渡す
function scriptCommand(path) {
    return "konsole -e python3 \"" + String(path) + "\"";
}

// スクリプトの登録先パス。同じ名前が既にあるときは -2, -3 と番号を足してずらす
function nextScriptPath(scripts, srcPath) {
    var name = String(srcPath).substring(String(srcPath).lastIndexOf("/") + 1);
    if (!/\.py$/i.test(name)) {
        name += ".py";
    }
    var base = name.replace(/\.py$/i, "");
    var used = {};
    for (var i = 0; i < scripts.length; i++) {
        used[scripts[i].path] = true;
    }
    var dest = scriptDir + "/" + base + ".py";
    var n = 2;
    while (used[dest]) {
        dest = scriptDir + "/" + base + "-" + n + ".py";
        n++;
    }
    return dest;
}

// スクリプトファイルを管理フォルダへ取り込むコマンド(登録先のフォルダが無ければ作る)
function loadScriptCommand(srcPath, destPath) {
    var dir = String(destPath).substring(0, String(destPath).lastIndexOf("/"));
    return "mkdir -p \"" + dir + "\"; cp " + shellQuote(srcPath) + " \"" + destPath + "\"";
}

// スクリプトの中身をファイルに書き戻すコマンド
function writeScriptCommand(path, text) {
    return "printf '%s' " + shellQuote(text) + " > \"" + path + "\"";
}

// スクリプトの中身を読むコマンド
function readScriptCommand(path) {
    return "cat \"" + path + "\"";
}

// スキャン結果(TSV)をアプリ一覧にする。
// 各要素は { name, exec, id }。NoDisplay のものや実行コマンドが空のものは除外し、
// 同じ id は後から読んだもの(ユーザー領域)で上書きする。name 順にソートして返す
function parseAppList(stdout) {
    var byId = {};
    var lines = String(stdout || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var parts = lines[i].split("\t");
        if (parts.length < 3) {
            continue;
        }
        var path = parts[0];
        var key = parts[1];
        var value = parts.slice(2).join("\t");
        var id = path.substring(path.lastIndexOf("/") + 1).replace(/\.desktop$/, "");
        var app = byId[id] || (byId[id] = { name: "", exec: "", id: id, hidden: false });
        if (key === "Name") {
            app.name = value;
        } else if (key === "Exec") {
            app.exec = value;
        } else if (key === "NoDisplay") {
            app.hidden = value.toLowerCase() === "true";
        }
    }
    var apps = [];
    for (var id2 in byId) {
        var a = byId[id2];
        a.exec = cleanExec(a.exec);
        if (a.hidden || a.exec === "") {
            continue;
        }
        apps.push(a);
    }
    apps.sort(function(x, y) {
        return x.name < y.name ? -1 : x.name > y.name ? 1 : 0;
    });
    return apps;
}

// コマンドが実行できる形になっているか(内容が空でなければよい)
function isRunnable(button) {
    return typeof button.content === "string" && button.content.trim() !== "";
}

// ボタンに表示する名前。名前が未設定なら内容から推測する
function buttonTitle(button) {
    if (button.label !== "") {
        return button.label;
    }
    if (button.type === "desktop") {
        // .desktop の Name= を名前の代わりにする
        var m = button.content.match(/^Name=(.*)$/m);
        if (m && m[1].trim() !== "") {
            return m[1].trim();
        }
        return ".desktop";
    }
    if (button.type === "script") {
        // スクリプトのファイル名を名前の代わりにする
        var s = String(button.content);
        return s.substring(s.lastIndexOf("/") + 1);
    }
    var words = button.content.trim().split(/\s+/);
    return words[0] || "";
}

// シェルの単一引用符で囲む。中の ' は '\'' に置き換える
function shellQuote(text) {
    return "'" + text.replace(/'/g, "'\\''") + "'";
}

// 実行エンジンに渡す文字列。
// エンジンは文字列をそのまま /bin/sh -c へ渡すので、端末と同じ bash で動かすために包む。
// 末尾のコメントは実行の識別子。エンジンは文字列が同じだと実行を1つにまとめてしまうため、
// 同じコマンドを同時に2回実行しても別々に結果を受け取れるように毎回変える(実行には影響しない)
function buildSource(command, tag) {
    return "bash -c " + shellQuote(command) + " # wiz-combt-" + tag;
}

// ボタンを起動する、実行エンジンへ渡す文字列。タイプによって起動方法が変わる
function runCommand(button, tag) {
    if (button.type === "desktop") {
        // 内容を一時ファイルに書いて kioclient に渡す。Exec= や Path= は kioclient が面倒を見る。
        // 起動しっぱなしにしないため、起動したら先に終わる kioclient はバックグラウンドで待つ
        var inner = "f=$(mktemp --suffix=.desktop); "
            + "printf '%s' " + shellQuote(button.content) + " > \"$f\"; "
            + "kioclient exec \"$f\" &";
        return buildSource(inner, tag);
    }
    if (button.type === "script") {
        // 管理フォルダの .py を Konsole の窓で動かす。窓の中で対話(待機)できる
        return buildSource(scriptCommand(button.content), tag);
    }
    return buildSource(button.content, tag);
}

// 終了結果が成功か。正常に終了し、かつ終了コードが0のとき
function isOk(result) {
    return result.exitStatus === 0 && result.exitCode === 0;
}

// 出力のうち、状況表示に使う部分を作る。
// 成功時は stdout の最後の行、失敗時は stderr の最後の行(stderr がなければ stdout)。なければ ""
function summaryLine(result) {
    var text = isOk(result) ? result.stdout : (result.stderr || result.stdout);
    var lines = (text || "").split("\n");
    for (var i = lines.length - 1; i >= 0; i--) {
        var line = lines[i].trim();
        if (line !== "") {
            return line.length > maxSummary ? line.slice(0, maxSummary) + "…" : line;
        }
    }
    return "";
}

// ===== バックアップ =====

// 変更時の自動上書き用。安定版ファイルだけを書き換える
function autoExportCommand(json) {
    return "printf '%s' " + shellQuote(json) + " > \"$HOME/wiz_combt_buttons.json\"";
}

// 周期バックアップ用。日時付きの世代ファイルを書き、世代数を超えた古いものを消す
function cycleBackupCommand(json, stamp, generations) {
    return "printf '%s' " + shellQuote(json)
        + " > \"$HOME/wiz_combt_buttons_" + stamp + ".json\"; "
        + "ls -1t \"$HOME\"/wiz_combt_buttons_*.json 2>/dev/null | tail -n +" + (generations + 1)
        + " | xargs -r rm -f";
}

// 周期バックアップを取るべきか。lastFile は最新の世代ファイル名(無ければ "")。
// 予定時刻は「最後の周期バックアップの**日付** + 間隔(日) の**時刻**」。
// PC を起動していない間に予定時刻を過ぎていた場合も、過ぎていさえすれば true になるので
// 次にウィジェットが動いたとき(起動直後)に追い越して取れる
function cyclicDue(lastFile, intervalDays, hour, minute, now) {
    if (!(intervalDays >= 1)) {
        return false;
    }
    var m = String(lastFile || "").match(/wiz_combt_buttons_(\d{8})-(\d{6})\.json$/);
    if (!m) {
        // 基準になる世代ファイルがまだ無いので、1枚作る
        return true;
    }
    var last = new Date(+m[1].slice(0, 4), +m[1].slice(4, 6) - 1, +m[1].slice(6, 8),
                        +m[2].slice(0, 2), +m[2].slice(2, 4));
    var due = new Date(last.getFullYear(), last.getMonth(), last.getDate() + intervalDays, hour, minute);
    return now.getTime() >= due.getTime();
}
