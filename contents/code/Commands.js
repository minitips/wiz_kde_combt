.pragma library

// ボタン定義の読み書きと、実行エンジンへ渡す文字列の組み立て。
// Plasma に依存しないので tests/ で単体試験できる(表示や実行の状態は持たない)

// 状況表示に出す出力の長さの上限(文字数)
var maxSummary = 160;

// 設定の buttons(JSON文字列)をボタン一覧にする。
// 戻り値は { buttons: [{label, icon, command}], error: "" }。読めなかったときは error に文言が入る。
// コマンドが空のボタンも、設定画面で編集中のものを消さないためにそのまま残す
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
        buttons.push({
            label: typeof b.label === "string" ? b.label : "",
            command: typeof b.command === "string" ? b.command : ""
        });
    }
    return { buttons: buttons, error: "" };
}

// ボタン一覧を設定に保存するJSON文字列にする
function serializeButtons(buttons) {
    return JSON.stringify(buttons);
}

// コマンドが実行できる形になっているか
function isRunnable(button) {
    return typeof button.command === "string" && button.command.trim() !== "";
}

// ボタンに表示する名前。名前が未設定ならコマンドの先頭の語を使う
function buttonTitle(button) {
    if (button.label !== "") {
        return button.label;
    }
    var words = button.command.trim().split(/\s+/);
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
