import QtQuick
import QtQuick.Controls as QQC2
import "../contents/ui/config"

// 設定ページ(ConfigGeneral.qml)の動きを試す(tests/run.sh から起動)。
// 特に、種類(.desktop など)を切り替えたときに行の表示が随時切り替わることを確かめる
Window {
    id: test

    visible: true
    width: 900
    height: 700

    property int passed: 0
    property int failed: 0
    property var page: null

    function fail(message) {
        throw new Error(message);
    }

    function ok(value, what) {
        if (!value) {
            fail(what || "条件が成り立たない");
        }
    }

    function eq(actual, expected, what) {
        if (actual !== expected) {
            fail((what || "") + " [" + actual + "] 、想定は [" + expected + "]");
        }
    }

    function check(name, body) {
        try {
            body();
            test.passed++;
            console.log("PASS " + name);
        } catch (e) {
            test.failed++;
            console.log("FAIL " + name + " :: " + e.message);
        }
    }

    // item ツリーから条件に合う要素を集める(children と data が重なるので訪問済みで一度だけ)
    function findAll(item, predicate, found, seen) {
        found = found || [];
        seen = seen || [];
        if (!item || seen.indexOf(item) >= 0) {
            return found;
        }
        seen.push(item);
        if (predicate(item)) {
            found.push(item);
        }
        var lists = [item.children, item.data, item.resources,
                     item.contentItem ? [item.contentItem] : [],
                     item.header ? [item.header] : [],
                     item.footer ? [item.footer] : []];
        for (var i = 0; i < lists.length; i++) {
            var list = lists[i] || [];
            for (var j = 0; j < list.length; j++) {
                findAll(list[j], predicate, found, seen);
            }
        }
        return found;
    }

    // 種類の選択肢(ComboBox)。model の件数で他の ComboBox と区別する
    function typeCombos() {
        return findAll(test.page, function(o) { return o instanceof QQC2.ComboBox && o.count === 3; });
    }

    // 編集するセットの選択肢(選択肢が5個のコンボボックス)
    function setCombo() {
        var list = findAll(test.page, function(o) { return o instanceof QQC2.ComboBox && o.count === 5; });
        return list.length >= 1 ? list[0] : null;
    }


    function visibleContentFields() {
        return findAll(test.page, function(o) {
            return o instanceof QQC2.TextField && o.visible
                && (String(o.placeholderText).indexOf("コマンド") === 0 || String(o.placeholderText).indexOf("プログラム") === 0);
        });
    }

    function visibleEditButtons() {
        return findAll(test.page, function(o) {
            return o instanceof QQC2.Button && o.visible && o.text === "内容を編集…";
        });
    }

    Component.onCompleted: {
        var component = Qt.createComponent("../contents/ui/config/ConfigGeneral.qml");
        if (component.status !== Component.Ready) {
            console.log("FAIL ConfigGeneral.qml を読めない :: " + component.errorString());
            Qt.quit();
            return;
        }
        // 設定ダイアログと同じように、cfg_ の値を作成時に渡す
        test.page = component.createObject(test.contentItem, {
            cfg_sets: JSON.stringify({ active: 0, sets: [
                [
                    { label: "A", type: "command", color: "", content: "echo a" },
                    { label: "B", type: "desktop", color: "", content: "" }
                ],
                [ { label: "C", type: "command", color: "", content: "konsole" } ],
                [], [], []
            ]}),
            cfg_buttons: JSON.stringify([
                { label: "A", type: "command", color: "", content: "echo a" }
            ]),
            cfg_columns: 3,
            // 試験では日本語表示を固定する(オフスクリーンのシステムロケールに依存しないため)
            cfg_language: "jp"
        });
        test.page.width = test.width;
        test.page.height = test.height;
        runTimer.start();
    }

    Timer {
        id: runTimer

        interval: 600
        running: false
        onTriggered: test.runAll()
    }

    function runAll() {
        var page = test.page;

        check("初期は1行欄だけが見える", function() {
            eq(test.visibleContentFields().length, 1, "見えている1行欄");
            eq(test.visibleEditButtons().length, 1, "見えている編集ボタン(.desktop行のもの)");
            var combos = test.typeCombos();
            eq(combos.length, 2, "種類の選択肢");
            eq(combos[0].currentIndex, 0, "1行目の種類");
            eq(combos[1].currentIndex, 1, "2行目の種類");
        });

        check("種類の選択肢は言語に従う(jp)", function() {
            var combo = test.typeCombos()[0];
            eq(combo.count, 3, "選択肢は3つ");
            eq(combo.textAt(0), "コマンド", "1つ目");
            eq(combo.textAt(1), ".desktop", "2つ目");
            eq(combo.textAt(2), "スクリプト", "3つ目");
        });

        check("1行目を.desktopに切り替えると表示が随時切り替わる", function() {
            var combos = test.typeCombos();
            combos[0].activated(1);
            eq(test.visibleContentFields().length, 0, "1行欄が隠れる");
            eq(test.visibleEditButtons().length, 2, "編集ボタンが増える");
            eq(JSON.parse(page.cfg_sets).sets[0][0].type, "desktop", "設定に反映される");
        });

        check("簡易エディターで保存すると先頭行の表示に反映される", function() {
            page.openEditor(0);
            var areas = findAll(page, function(o) { return o instanceof QQC2.TextArea; });
            ok(areas.length >= 1, "エディターの欄がある");
            areas[0].text = "[Desktop Entry]\nType=Application\nExec=echo hi";
            var save = findAll(page, function(o) { return o instanceof QQC2.Button && o.text === "保存"; })[0];
            ok(save, "保存ボタンがある");
            save.clicked();
            eq(page.items[0].content, "[Desktop Entry]\nType=Application\nExec=echo hi", "内容が保存される");
            var preview = findAll(page, function(o) {
                return o instanceof QQC2.Label && o.text === "[Desktop Entry]";
            });
            ok(preview.length >= 1, "先頭行の表示が出る");
        });

        check("コマンドに戻すと保存済みの内容が入った欄に戻る", function() {
            var combos = test.typeCombos();
            combos[0].activated(0);
            var fields = test.visibleContentFields();
            eq(fields.length, 1, "1行欄が戻る");
            eq(fields[0].text, "[Desktop Entry]\nType=Application\nExec=echo hi", "エディターで保存した内容が入る");
            eq(test.visibleEditButtons().length, 1, "編集ボタンが1つに戻る");
        });

        check("セットの選択肢で編集対象を切り替えられる", function() {
            var sc = test.setCombo();
            ok(sc !== null, "セットの選択肢がある");
            eq(sc.currentIndex, 0, "編集対象はセット1");
            sc.activated(1);
            var fields = test.visibleContentFields();
            eq(fields.length, 1, "セット2の1行欄");
            eq(fields[0].text, "konsole", "セット2の内容(C)が入る");
            eq(JSON.parse(page.cfg_sets).sets[0].length, 2, "セット1は無傷");
            sc.activated(0);
            eq(test.visibleContentFields().length, 1, "セット1に戻る");
        });

        check("セット2への追加は cfg_sets の該当セットに入る", function() {
            var sc = test.setCombo();
            sc.activated(1);
            page.addButton();
            eq(JSON.parse(page.cfg_sets).sets[1].length, 2, "セット2に追加される(C + 空欄)");
            sc.activated(0);
            eq(JSON.parse(page.cfg_sets).sets[0].length, 2, "セット1は無傷");
        });

        check("アプリ検索: 絞り込みと選択で exec 付きのコマンドが入る", function() {
            test.setCombo().activated(1);           // 編集対象をセット2へ
            page.addButton();                       // 空行を追加(コマンドの行)
            // スキャンを不要にするため、偽のアプリ一覧を注入
            page.appList = [
                { name: "DestTop", exec: "desttop %f", id: "desttop" },
                { name: "Other", exec: "other --flag", id: "other" }
            ];
            page.openAppSearch(page.items.length - 1);
            var fields = test.findAll(page, function(o) {
                return o instanceof QQC2.TextField && String(o.placeholderText).indexOf("名前・コマンド") === 0;
            });
            eq(fields.length, 1, "検索欄がある");
            fields[0].text = "dest";
            var targets = test.findAll(page, function(o) {
                return o instanceof QQC2.ItemDelegate && String(o.text).indexOf("DestTop") >= 0;
            });
            eq(targets.length, 1, "dest で DestTop に絞り込まれる(Other は消える)");
            targets[0].clicked();
            var s = JSON.parse(page.cfg_sets);
            var row = s.sets[1][s.sets[1].length - 1];
            eq(row.content, "exec desttop", "選択で exec を付けたコマンドが入る(フィールドコード除去)");
            eq(row.label, "DestTop", "名前が空ならアプリ名が入る");
            test.setCombo().activated(0);
        });

        check("スクリプトの行はパス表示と読み込みボタンに切り替わる", function() {
            test.setCombo().activated(1);           // 編集対象をセット2へ(C + 空行 + desttop行)
            var combos = test.typeCombos();
            combos[combos.length - 1].activated(2); // 末尾の行(desttop)をスクリプトへ
            eq(test.visibleContentFields().length, 2, "1行欄はコマンド行の2つだけ");
            var loads = test.findAll(page, function(o) {
                return o instanceof QQC2.Button && o.visible && o.text === "読み込む…";
            });
            eq(loads.length, 1, "読み込む…ボタンがある");
            eq(JSON.parse(page.cfg_sets).sets[1][2].type, "script", "設定に反映される");
            combos[combos.length - 1].activated(0); // コマンドへ戻す
            eq(test.visibleContentFields().length, 3, "1行欄が戻る");
            eq(JSON.parse(page.cfg_sets).sets[1][2].content, "exec desttop", "戻しても内容は無傷");
            test.setCombo().activated(0);
        });

        test.finish();
    }

    function finish() {
        console.log((test.failed === 0 ? "ALL PASSED" : "FAILED")
                    + " (" + test.passed + " passed, " + test.failed + " failed)");
        Qt.quit();
    }

    Timer {
        interval: 20000
        running: true
        onTriggered: {
            console.log("TIMEOUT (passed=" + test.passed + ", failed=" + test.failed + ")");
            Qt.quit();
        }
    }
}
