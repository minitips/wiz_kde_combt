// contents/code/Commands.js の単体試験。Plasma が無くても動く(node tests/test_commands.js)
"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const vm = require("node:vm");
const { execFileSync } = require("node:child_process");

// QML 専用の .pragma 行は node では読めないので外してから読み込む。
// 関数はすべてトップレベルにあるので、実行した文脈のオブジェクトがそのままXxxになる
const here = __dirname;
function loadJs(rel) {
    const source = fs.readFileSync(path.join(here, "..", "contents", "code", rel), "utf8")
        .replace(/^\.pragma\s+library\s*$/m, "");
    const ctx = vm.createContext({});
    vm.runInContext(source, ctx);
    return ctx;
}
const Commands = loadJs("Commands.js");
const Strings = loadJs("Strings.js");

let passed = 0;
function test(name, body) {
    try {
        body();
        passed++;
        console.log("PASS " + name);
    } catch (e) {
        console.log("FAIL " + name + "\n     " + (e && e.message ? e.message : e));
        process.exitCode = 1;
    }
}

// 文字列を /bin/sh -c に渡したときの出力(末尾の改行を除く)
function shRun(text, env) {
    return execFileSync("/bin/sh", ["-c", text], {
        encoding: "utf8",
        env: env ? Object.assign({}, process.env, env) : process.env
    }).replace(/\n$/, "");
}

test("parseButtons: 既定値(main.xml)が読める", () => {
    // 既定値はXMLの中にあるので、エスケープを戻してから確かめる
    const xml = fs.readFileSync(path.join(here, "..", "contents", "config", "main.xml"), "utf8");
    const m = xml.match(/<entry name="buttons"[^>]*>[\s\S]*?<default>([\s\S]*?)<\/default>/);
    assert.ok(m, "main.xml に buttons の既定値がある");
    const json = m[1].replace(/&quot;/g, "\"").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&");
    const parsed = Commands.parseButtons(json);
    assert.equal(parsed.errorId, "", "エラー無し");
    assert.ok(parsed.buttons.length >= 1);
    for (const b of parsed.buttons) {
        assert.ok(Commands.isRunnable(b), "既定のボタンはすべて実行できる: " + JSON.stringify(b));
        assert.notEqual(Commands.buttonTitle(b), "");
        assert.equal(b.type, "command", "既定はコマンドタイプ");
    }
    assert.equal(parsed.buttons.find((b) => b.label === "Dolphin").content, "dolphin &");
    // 保存形式は既定値と同じ(何も変更していないのに「変更あり」とならないようにする)
    assert.equal(Commands.serializeButtons(parsed.buttons), json);
});

test("parseButtons: 各ボタンは label / type / color / content を持つ", () => {
    const parsed = Commands.parseButtons(
        '[{"label":"A","type":"command","content":"echo a"},{"label":"B","type":"desktop","content":"[Desktop Entry]"}]');
    assert.equal(parsed.errorId, "");
    assert.deepEqual(JSON.parse(JSON.stringify(parsed.buttons)), [
        { label: "A", type: "command", color: "", content: "echo a" },
        { label: "B", type: "desktop", color: "", content: "[Desktop Entry]" }
    ]);
});

test("parseButtons: color が付いたボタンは色をそのまま残す", () => {
    const parsed = Commands.parseButtons('[{"label":"A","type":"command","color":"#ff60a917","content":"echo a"}]');
    assert.equal(parsed.buttons[0].color, "#ff60a917");
    assert.equal(Commands.serializeButtons(parsed.buttons),
        '[{"label":"A","type":"command","color":"#ff60a917","content":"echo a"}]');
});

test("parseButtons: 旧形式 {label, command} はコマンドタイプに引き継ぐ", () => {
    const parsed = Commands.parseButtons('[{"label":"A","command":"echo a"},{"label":"B","icon":"folder","command":"echo b"}]');
    assert.equal(parsed.errorId, "");
    assert.deepEqual(JSON.parse(JSON.stringify(parsed.buttons)), [
        { label: "A", type: "command", color: "", content: "echo a" },
        { label: "B", type: "command", color: "", content: "echo b" }
    ]);
});

test("parseButtons: 未知の type はコマンドタイプに置き換える", () => {
    const parsed = Commands.parseButtons('[{"label":"A","type":"macro","content":"echo a"}]');
    assert.equal(parsed.buttons[0].type, "command");
});

test("typeIndex / typeName: 選択肢の対応が取れている", () => {
    assert.equal(Commands.typeIndex("command"), 0);
    assert.equal(Commands.typeIndex("desktop"), 1);
    assert.equal(Commands.typeIndex("script"), 2);
    assert.equal(Commands.typeIndex("unknown"), 0);
    assert.equal(Commands.typeName("desktop"), ".desktop");
    assert.equal(Commands.typeName("script"), "スクリプト");
});

test("parseButtons: 旧ネイティブ実行タイプは exec を付けたコマンドへ移行する", () => {
    const parsed = Commands.parseButtons('[{"label":"A","type":"native","content":"dolphin"},{"label":"B","type":"native","content":"echo x\\necho y"},{"label":"C","type":"native","content":"  "}]');
    assert.equal(parsed.buttons[0].type, "command");
    assert.equal(parsed.buttons[0].content, "exec dolphin");
    // 改行は空白に潰す。内容が空のときは exec を付けない
    assert.equal(parsed.buttons[1].content, "exec echo x echo y");
    assert.equal(parsed.buttons[2].content.trim(), "", "空白だけの内容には exec を付けない");
});

test("parseButtons: コマンドが空のボタンも残る(設定画面で編集中のものを消さない)", () => {
    const parsed = Commands.parseButtons('[{"label":"","type":"command","content":""}]');
    assert.equal(parsed.buttons.length, 1);
    assert.equal(Commands.isRunnable(parsed.buttons[0]), false);
});

test("parseButtons: 壊れたJSONは言語中立な識別子を返す", () => {
    const parsed = Commands.parseButtons('[{"label": "A",');
    // 別の文脈で作った配列なので、中身ではなく個数で確かめる
    assert.equal(parsed.buttons.length, 0);
    assert.equal(parsed.errorId, "parseFailed");
    assert.ok(parsed.errorDetail.length > 0, "詳細(Exception文言)が入る");
});

test("parseButtons: 一覧以外は言語中立な識別子を返す", () => {
    assert.equal(Commands.parseButtons('{"label":"A"}').errorId, "notList");
    assert.equal(Commands.parseButtons("").errorId, "parseFailed");
});

test("parseButtons: オブジェクトでない要素は飛ばし、型が違う欄は空にする", () => {
    const parsed = Commands.parseButtons('[null, 3, "x", {"label": 5, "type": "desktop", "command": "echo ok"}]');
    assert.equal(parsed.buttons.length, 1);
    assert.deepEqual(JSON.parse(JSON.stringify(parsed.buttons[0])),
        { label: "", type: "desktop", color: "", content: "echo ok" });
});

test("isRunnable: 空白だけの内容は実行できない", () => {
    assert.equal(Commands.isRunnable({ type: "command", content: "echo ok" }), true);
    assert.equal(Commands.isRunnable({ type: "desktop", content: " [Desktop Entry] " }), true);
    assert.equal(Commands.isRunnable({ type: "command", content: "  \t " }), false);
    assert.equal(Commands.isRunnable({ type: "command", content: "" }), false);
});

test("buttonTitle: 名前が無ければ内容から推測する", () => {
    assert.equal(Commands.buttonTitle({ label: "更新", type: "command", content: "pacman -Syu" }), "更新");
    assert.equal(Commands.buttonTitle({ label: "", type: "command", content: "  notify-send \"a b\" c" }), "notify-send");
    assert.equal(Commands.buttonTitle({ label: "", type: "desktop", content: "[Desktop Entry]\nName=メモ帳\nExec=kwrite" }), "メモ帳");
    assert.equal(Commands.buttonTitle({ label: "", type: "desktop", content: "[Desktop Entry]" }), ".desktop");
    assert.equal(Commands.buttonTitle({ label: "", type: "command", content: "" }), "");
});

test("shellQuote: 単一引用符が混じる文字列がそのままシェルに届く", () => {
    const samples = [
        "echo hello",
        "echo \"it's ok\"",
        "echo 'single' and \"double\"",
        "it's a \\' test \\ end",
        "a ' b '' c",
    ];
    for (const s of samples) {
        assert.equal(shRun("printf '%s' " + Commands.shellQuote(s)), s);
    }
});

test("buildSource: bash で動き、末尾の識別子は実行に影響しない", () => {
    // 外側は /bin/sh なので、中が bash であることは $0 でわかる
    assert.equal(shRun(Commands.buildSource("echo $0", 1)), "bash");
    assert.equal(shRun(Commands.buildSource("echo \"a b\" | tr a Z", 2)), "Z b");
    assert.equal(shRun(Commands.buildSource("printf '%s\\n' \"it's ok\"", 3)), "it's ok");
    // bash だけの機能(配列)が使える
    assert.equal(shRun(Commands.buildSource("a=(x y); echo ${a[1]}", 4)), "y");
    // 改行を含むコマンド
    assert.equal(shRun(Commands.buildSource("echo one\necho two", 5)), "one\ntwo");
    // 終了コードはそのまま届く
    assert.throws(() => shRun(Commands.buildSource("exit 3", 6)), (e) => e.status === 3);
});

test("buildSource: 識別子ごとに違う文字列になる", () => {
    const a = Commands.buildSource("echo same", 1);
    const b = Commands.buildSource("echo same", 2);
    assert.notEqual(a, b);
});

test("runCommand: コマンドタイプは内容をそのまま実行する", () => {
    const b = { label: "", type: "command", content: "echo run-cmd" };
    assert.equal(shRun(Commands.runCommand(b, 1)), "run-cmd");
});

test("appCommand: exec を付けて、フィールドコードを除く", () => {
    assert.equal(Commands.appCommand("dolphin %U"), "exec dolphin");
    assert.equal(Commands.appCommand("/usr/bin/app --flag %f"), "exec /usr/bin/app --flag");
});

test("scanScriptsCommand: スクリプト置き場の .py を列挙する", () => {
    const c = Commands.scanScriptsCommand();
    assert.ok(c.startsWith("find "), "find で始まる");
    assert.ok(c.indexOf("wiz_combt_scripts") >= 0, "スクリプト置き場を見る");
    assert.ok(c.indexOf("*.py") >= 0, "py だけを探す");
});

test("parseScriptList: TSVを解析し、拡張子なしの名前順に並べる", () => {
    const out = "/home/t/wiz_combt_scripts/beta.py\tbeta.py\n/home/t/wiz_combt_scripts/alpha.py\talpha.py\n";
    const list = Commands.parseScriptList(out);
    assert.equal(list.length, 2);
    assert.equal(list[0].name, "alpha");
    assert.equal(list[0].path, "/home/t/wiz_combt_scripts/alpha.py");
    assert.equal(list[1].name, "beta");
    // 空行や壊れた行は無視する
    assert.equal(Commands.parseScriptList("\nbroken\n").length, 0);
});

test("script のファイル: 書き戻し・読み込み・取り込みが実際に動く", () => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "wiz-script-"));
    const p = path.join(dir, "a.py");
    // 書き戻し
    shRun(Commands.buildSource(Commands.writeScriptCommand(p, "print('あ') # コメント"), 1));
    assert.equal(fs.readFileSync(p, "utf8"), "print('あ') # コメント");
    // 読み込み
    assert.equal(shRun(Commands.buildSource(Commands.readScriptCommand(p), 2)), "print('あ') # コメント");
    // 取り込み(登録先フォルダが無くても作る)
    const src = path.join(dir, "src.py");
    fs.writeFileSync(src, "print('copy')", "utf8");
    const dest = path.join(dir, "sub", "a.py");
    shRun(Commands.buildSource(Commands.loadScriptCommand(src, dest), 3));
    assert.equal(fs.readFileSync(dest, "utf8"), "print('copy')");
    fs.rmSync(dir, { recursive: true, force: true });
});

test("scriptCommand: Konsole で動かす(& なしで窓を生存させる)", () => {
    assert.equal(Commands.scriptCommand("/home/t/wiz_combt_scripts/a.py"),
                 "konsole -e python3 \"/home/t/wiz_combt_scripts/a.py\"");
});

test("runCommand: スクリプトタイプは Konsole で動かす", () => {
    const c = Commands.runCommand({ label: "", type: "script", content: "/home/t/wiz_combt_scripts/a.py" }, 1);
    assert.ok(c.startsWith("bash -c "), "bash で包まれる");
    assert.ok(c.indexOf("konsole -e python3 \"/home/t/wiz_combt_scripts/a.py\"") >= 0, "Konsole で実行");
    assert.ok(c.indexOf("&") < 0, "& は付けない(即落ち防止)");
});

test("nextScriptPath: 登録先は管理フォルダで、名前が重なったら番号をずらす", () => {
    const dir = Commands.scriptDir;
    assert.equal(Commands.nextScriptPath([], "/tmp/x/memo.py"), dir + "/memo.py");
    const used = [{ name: "memo", path: dir + "/memo.py" }];
    assert.equal(Commands.nextScriptPath(used, "/tmp/x/memo.py"), dir + "/memo-2.py");
    const more = used.concat([{ name: "memo-2", path: dir + "/memo-2.py" }]);
    assert.equal(Commands.nextScriptPath(more, "/tmp/x/memo.py"), dir + "/memo-3.py");
});

test("runCommand: desktopタイプは内容を .desktop ファイルにして起動する", () => {
    // kioclient を偽物に差し替えて、渡されたファイルに内容が書かれているか確かめる
    // (本物と同じ `kioclient exec <ファイル>` の形で呼ばれるので、第2引数がファイル)
    const bin = fs.mkdtempSync(path.join(os.tmpdir(), "wiz-fakebin-"));
    const marker = path.join(os.tmpdir(), "wiz_kioclient_marker.txt");
    fs.rmSync(marker, { force: true });
    fs.writeFileSync(path.join(bin, "kioclient"), "#!/bin/sh\nprintf 'EXEC %s\\n' \"$2\" >> " + JSON.stringify(marker) + "\n");
    fs.chmodSync(path.join(bin, "kioclient"), 0o755);

    const content = "[Desktop Entry]\nType=Application\nName=テスト\nExec=echo hi\n";
    const b = { label: "", type: "desktop", content: content };
    shRun(Commands.runCommand(b, 1), { PATH: bin + ":" + process.env.PATH });

    // 起動はバックグラウンドなので、書き込みを少し待つ
    let text = "";
    for (let i = 0; i < 30 && text === ""; i++) {
        text = fs.existsSync(marker) ? fs.readFileSync(marker, "utf8") : "";
        if (text === "") {
            execFileSync("/bin/sleep", ["0.1"]);
        }
    }
    fs.rmSync(bin, { recursive: true, force: true });
    fs.rmSync(marker, { force: true });
    assert.match(text, /^EXEC \S+\.desktop$/m, "kioclient に .desktop のパスが渡る");

    // 渡されたファイルの中身は、ファイル名の取り出しと同じ方法で確かめる
    const fileLine = text.split("\n").find((l) => l.startsWith("EXEC "));
    const got = fileLine.slice(5);
    assert.equal(fs.readFileSync(got, "utf8"), content);
    fs.rmSync(got, { force: true });
});

test("isOk: 正常終了して終了コード0のときだけ成功", () => {
    assert.equal(Commands.isOk({ exitCode: 0, exitStatus: 0 }), true);
    assert.equal(Commands.isOk({ exitCode: 1, exitStatus: 0 }), false);
    assert.equal(Commands.isOk({ exitCode: 0, exitStatus: 1 }), false);
});

test("summaryLine: 成功はstdoutの最後の行、失敗はstderrの最後の行", () => {
    assert.equal(Commands.summaryLine({ exitCode: 0, exitStatus: 0, stdout: "one\ntwo\n\n", stderr: "" }), "two");
    assert.equal(Commands.summaryLine({ exitCode: 1, exitStatus: 0, stdout: "out\n", stderr: "err1\nerr2\n" }), "err2");
    assert.equal(Commands.summaryLine({ exitCode: 1, exitStatus: 0, stdout: "out\n", stderr: "" }), "out");
    assert.equal(Commands.summaryLine({ exitCode: 0, exitStatus: 0, stdout: "", stderr: "" }), "");
});

test("summaryLine: 長い行は切る", () => {
    const long = "x".repeat(500);
    const s = Commands.summaryLine({ exitCode: 0, exitStatus: 0, stdout: long + "\n", stderr: "" });
    assert.ok(s.endsWith("…"));
    assert.equal(s.length, Commands.maxSummary + 1);
});

test("cyclicDue: 予定時刻を過ぎたら取る(取りこぼしも拾う)", () => {
    const last = "wiz_combt_buttons_20261202-221500.json";
    // 間隔2日なら、翌々日の 22:15 が予定時刻
    assert.equal(Commands.cyclicDue(last, 2, 22, 15, new Date(2026, 11, 4, 21, 59)), false, "予定時刻の前はまだ");
    assert.equal(Commands.cyclicDue(last, 2, 22, 15, new Date(2026, 11, 4, 22, 15)), true, "予定時刻になった");
    assert.equal(Commands.cyclicDue(last, 2, 22, 15, new Date(2026, 11, 5, 9, 0)), true, "PCを止めていた日を追い越す");
    // 間隔が1日なら毎日
    assert.equal(Commands.cyclicDue(last, 1, 22, 15, new Date(2026, 11, 3, 22, 16)), true, "翌日の予定時刻");
    assert.equal(Commands.cyclicDue(last, 1, 22, 15, new Date(2026, 11, 3, 10, 0)), false, "翌日でも時刻前");
    // 基準ファイルが無ければ1枚作る、間隔が異常なら何もしない
    assert.equal(Commands.cyclicDue("", 2, 22, 15, new Date()), true);
    assert.equal(Commands.cyclicDue(last, 0, 22, 15, new Date(2026, 11, 30, 0, 0)), false);
    // 関係ないファイル名は基準にできないので1枚作る
    assert.equal(Commands.cyclicDue("メモ.txt", 2, 22, 15, new Date()), true);
});

test("autoExportCommand: 安定版ファイルに上書きする", () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "wiz-home-"));
    shRun(Commands.autoExportCommand('{"a":1}'), { HOME: home });
    assert.equal(fs.readFileSync(path.join(home, "wiz_combt_buttons.json"), "utf8"), '{"a":1}');
    shRun(Commands.autoExportCommand('{"b":2}'), { HOME: home });
    assert.equal(fs.readFileSync(path.join(home, "wiz_combt_buttons.json"), "utf8"), '{"b":2}', "上書きされる");
    fs.rmSync(home, { recursive: true, force: true });
});

test("cycleBackupCommand: 日時付きファイルを作り、世代数を超えた古いものを消す", () => {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), "wiz-home-"));
    // 古い順に3枚作る(mtime も古い順にずらす)
    const days = ["20261201-100000", "20261202-100000", "20261203-100000"];
    days.forEach(function(d, i) {
        const f = path.join(home, "wiz_combt_buttons_" + d + ".json");
        fs.writeFileSync(f, d);
        const t = new Date(2026, 11, 1 + i, 10, 0);
        fs.utimesSync(f, t, t);
    });
    shRun(Commands.cycleBackupCommand('{"n":4}', "20261204-100000", 3), { HOME: home });
    // 4枚になるので、最も古い1枚だけが消える
    assert.ok(!fs.existsSync(path.join(home, "wiz_combt_buttons_20261201-100000.json")), "最古が消える");
    assert.ok(fs.existsSync(path.join(home, "wiz_combt_buttons_20261202-100000.json")));
    assert.ok(fs.existsSync(path.join(home, "wiz_combt_buttons_20261203-100000.json")));
    const newest = path.join(home, "wiz_combt_buttons_20261204-100000.json");
    assert.equal(fs.readFileSync(newest, "utf8"), '{"n":4}', "新しい世代が書かれる");
    fs.rmSync(home, { recursive: true, force: true });
});

test("resolveLang: 設定とOS言語から表示言語を決める", () => {
    // 設定での固定(jp/us)は OS 言語より強い
    assert.equal(Strings.resolveLang("jp", "en_US"), "ja");
    assert.equal(Strings.resolveLang("us", "ja_JP"), "en");
    // auto は OS 言語に従い、対応外(zh など)は English にフォールバックする(設計メモどおり)
    assert.equal(Strings.resolveLang("auto", "ja_JP"), "ja");
    assert.equal(Strings.resolveLang("auto", "en_US"), "en");
    assert.equal(Strings.resolveLang("auto", "zh_CN"), "en");
    assert.equal(Strings.resolveLang("auto", ""), "en");
    assert.equal(Strings.resolveLang(undefined, "ja_JP"), "ja");
});

test("langIndex: 言語ページの選択肢の位置", () => {
    assert.equal(Strings.langIndex("auto"), 0);
    assert.equal(Strings.langIndex("jp"), 1);
    assert.equal(Strings.langIndex("us"), 2);
    assert.equal(Strings.langIndex("zz"), 0);
});

test("tr: 辞書引きと %N の置き換え、欠落時のフォールバック", () => {
    assert.equal(Strings.tr("ja", "catBackup"), "バックアップ");
    assert.equal(Strings.tr("en", "catBackup"), "Backup");
    assert.equal(Strings.tr("ja", "errParse").replace("%1", "xxx"), "設定の内容を読めません: xxx");
    assert.equal(Strings.tr("en", "importOk").replace("%1", "3"), "Imported 3 button(s). OK/Apply saves them.");
    // 未知の鍵・未知の言語
    assert.equal(Strings.tr("ja", "__no_such__"), "__no_such__");
    assert.equal(Strings.tr("zz", "catButtons"), "Buttons", "不明な言語は English");
});

test("setCount: 5固定", () => {
    assert.equal(Commands.setCount, 5);
});

test("parseSets: 新形式は active+5セットで読める", () => {
    const env = JSON.stringify({ active: 2, sets: [ [], [], [{label:"A",type:"command",color:"",content:"echo a"}], [], [] ] });
    const d = Commands.parseSets(env, "");
    assert.equal(d.active, 2);
    assert.equal(d.sets.length, Commands.setCount);
    assert.equal(d.sets[2].length, 1);
    assert.equal(d.sets[2][0].label, "A");
    assert.equal(d.errorId, "");
});

test("parseSets: active の範囲外は 0、足りないセットは空で補う", () => {
    const env = JSON.stringify({ active: 9, sets: [ [], [{label:"C",type:"command",color:"",content:"konsole"}] ] });
    const d = Commands.parseSets(env, "");
    assert.equal(d.active, 0);
    assert.equal(d.sets.length, Commands.setCount);
    assert.equal(d.sets[1][0].content, "konsole");
});

test("parseSets: 旧形式(ボタン配列)はセット1へ移行", () => {
    const d = Commands.parseSets('[{"label":"A","command":"echo a"}]', "");
    assert.equal(d.active, 0);
    assert.equal(d.sets[0].length, 1);
    assert.equal(d.sets[0][0].content, "echo a");
    for (let i = 1; i < Commands.setCount; i++) {
        assert.equal(d.sets[i].length, 0, "セット" + (i + 1) + "は空");
    }
    assert.equal(d.errorId, "");
});

test("parseSets: sets が空なら旧 buttons 値から移行", () => {
    const d = Commands.parseSets("", '[{"label":"A","command":"echo a"}]');
    assert.equal(d.sets[0][0].label, "A");
});

test("parseSets: 新形式が壊れていれば旧値で復旧、両方壊れたらエラー", () => {
    const ok = Commands.parseSets("{broken", '[{"label":"A","command":"echo a"}]');
    assert.equal(ok.sets[0].length, 1);
    assert.equal(ok.errorId, "");
    const bad = Commands.parseSets("{broken", "{broken");
    assert.equal(bad.errorId, "parseFailed");
    assert.equal(bad.sets.length, Commands.setCount);
});

test("serializeSets/parseSets: 往復で一致", () => {
    const sets = [[{label:"A",type:"command",color:"",content:"echo a"}],[],[],[],[]];
    const json = Commands.serializeSets(1, sets);
    assert.equal(json, '{"active":1,"sets":[[{"label":"A","type":"command","color":"","content":"echo a"}],[],[],[],[]]}');
    const d = Commands.parseSets(json, "");
    assert.equal(d.active, 1);
    assert.deepEqual(JSON.parse(JSON.stringify(d.sets)), sets);
});

test("cleanExec: フィールドコードを取り除く", () => {
    assert.equal(Commands.cleanExec("drawy %f"), "drawy");
    assert.equal(Commands.cleanExec("code --new-window %U"), "code --new-window");
    assert.equal(Commands.cleanExec("kwrite %F  "), "kwrite");
    assert.equal(Commands.cleanExec("%f"), "");
    assert.equal(Commands.cleanExec(""), "");
});

test("scanAppsCommand: .desktop を列挙するコマンドになっている(実シェルで検証)", () => {
    const cmd = Commands.scanAppsCommand();
    assert.ok(cmd.indexOf("/usr/share/applications") >= 0, "システム領域を含む");
    assert.ok(cmd.indexOf(".local/share/applications") >= 0, "ユーザー領域を含む");
    const out = shRun(cmd);
    assert.match(out, /\.desktop\tName\t/m, "Name が TSV で返る");
    assert.match(out, /\.desktop\tExec\t/m, "Exec が TSV で返る");
});

test("parseAppList: TSVを解析し、NoDisplay/空実行を除外、後勝ちで上書き、name順", () => {
    const out = [
        "/usr/share/applications/a.desktop\tName\tAppA",
        "/usr/share/applications/a.desktop\tExec\ta-run %f",
        "/usr/share/applications/hidden.desktop\tName\tHidden",
        "/usr/share/applications/hidden.desktop\tExec\thidden",
        "/usr/share/applications/hidden.desktop\tNoDisplay\ttrue",
        "/usr/share/applications/nolaunch.desktop\tName\tNoLaunch",
        "/usr/share/applications/nolaunch.desktop\tExec\t%k",
        "/home/st/.local/share/applications/a.desktop\tName\tAppA-user",
        "/home/st/.local/share/applications/a.desktop\tExec\ta-run-user",
    ].join("\n");
    const apps = Commands.parseAppList(out);
    const ids = apps.map(a => a.id);
    assert.ok(ids.indexOf("a") >= 0, "a は残る");
    assert.ok(ids.indexOf("hidden") < 0, "NoDisplay は除外");
    assert.ok(ids.indexOf("nolaunch") < 0, "実行コマンドが空になるものは除外");
    const a = apps.find(x => x.id === "a");
    assert.equal(a.name, "AppA-user", "ユーザー領域で上書き");
    assert.equal(a.exec, "a-run-user", "フィールドコードが除かれる");
    const names = apps.map(x => x.name);
    assert.deepEqual(names, names.slice().sort(), "name 順にソート");
});

console.log((process.exitCode ? "FAILED" : "ALL PASSED") + " (" + passed + " cases)");
