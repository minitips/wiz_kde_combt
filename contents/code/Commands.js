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
    { id: "native", name: "ネイティブ実行" },
    { id: "desktop", name: ".desktop" }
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

// 設定の buttons(JSON文字列)をボタン一覧にする。
// 戻り値は { buttons: [...], error: "" }。読めなかったときは error に文言が入る。
// 旧形式 {label, command} も {label, type:"command", content} に直して読む。
// 内容が空のボタンも、設定画面で編集中のものを消さないためにそのまま残す
function parseButtons(json) {
    var list;
    try {
        list = JSON.parse(json);
    } catch (e) {
        return { buttons: [], error: "設定の内容を読めません: " + e.message };
    }
    if (!Array.isArray(list)) {
        return { buttons: [], error: "設定の内容が一覧になっていません" };
    }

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
        buttons.push({
            label: typeof b.label === "string" ? b.label : "",
            type: type,
            color: typeof b.color === "string" ? b.color : "",
            content: content
        });
    }
    return { buttons: buttons, error: "" };
}

// ボタン一覧を設定や書き出しに使うJSON文字列にする
function serializeButtons(buttons) {
    return JSON.stringify(buttons);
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
    if (button.type === "native") {
        // シェルを exec で置き換えて、内容を1つのプログラムとして直接起動する。
        // ネイティブ実行は1プログラム+引数なので、改行が混ざったら空白に潰す。
        // 末尾に & を付けて起動しっぱなしにする(plasmashell の再起動で道連れにしないため。
        // 内容に & を書いてあっても重複しないように先に剥がす)
        var prog = button.content.replace(/\s*\n\s*/g, " ").replace(/\s*&+\s*$/, "").trim();
        return buildSource("exec " + prog + " &", tag);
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
