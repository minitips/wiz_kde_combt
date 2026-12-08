import QtQuick
import QtQuick.Controls as QQC2
import org.kde.plasma.plasma5support as P5Support
import "../contents/ui/config"

// バックアップページ(ConfigBackup.qml)の動きを試す(tests/run.sh から起動)。
// ホームフォルダは tests/run.sh が一時フォルダに差し替えているので、本物の設定を汚さない
Window {
    id: test

    visible: true
    width: 800
    height: 600

    property int passed: 0
    property int failed: 0
    property var page: null
    // 書き出し前の内容(セット構造の envelope)と、読み込み確認に使う別の内容
    readonly property string originalJson: JSON.stringify({ active: 0, sets: [
        [
            { label: "A", type: "command", color: "", content: "echo a" },
            { label: "B", type: "desktop", color: "", content: "[Desktop Entry]\nExec=x" }
        ],
        [], [], [], []
    ]})
    readonly property string otherJson: JSON.stringify({ active: 1, sets: [
        [],
        [ { label: "C", type: "command", color: "", content: "konsole" } ],
        [], [], []
    ]})

    function fail(message) {
        throw new Error(message);
    }

    function ok(value, what) {
        if (!value) {
            fail(what || "条件が成り立たない");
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
                     item.contentItem ? [item.contentItem] : []];
        for (var i = 0; i < lists.length; i++) {
            var list = lists[i] || [];
            for (var j = 0; j < list.length; j++) {
                findAll(list[j], predicate, found, seen);
            }
        }
        return found;
    }

    function buttonByText(text) {
        var list = findAll(test.page, function(o) {
            return o instanceof QQC2.Button && o.text === text;
        });
        return list.length >= 1 ? list[0] : null;
    }

    // 実行が終わるのを待つ(状態ラベルの文言が空でなくなったら次へ)
    function waitForStatus(name, thenFn) {
        waitTimer.retry = 0;
        waitTimer.tick = function() {
            if (test.page.children.length > 0 && test.findStatus() !== "") {
                check(name, thenFn);
                test.next();
            }
        };
        waitTimer.start();
    }

    function findStatus() {
        var labels = findAll(test.page, function(o) {
            return o instanceof QQC2.Label && o.objectName === "backupStatus";
        });
        return labels.length >= 1 ? labels[0].text : "";
    }

    function next() {
        waitTimer.stop();
        step++;
        runTimer.start();
    }

    property int step: 0

    Timer {
        id: runTimer

        interval: 200
        onTriggered: test.runStep()
    }

    Timer {
        id: waitTimer

        property int retry: 0
        property var tick: null

        interval: 150
        repeat: true
        running: false
        onTriggered: {
            retry++;
            if (retry > 80) {
                console.log("FAIL 待ち時間超過 (step=" + test.step + ")");
                test.failed++;
                test.finish();
                return;
            }
            if (tick) {
                tick();
            }
        }
    }

    Component.onCompleted: {
        var component = Qt.createComponent("../contents/ui/config/ConfigBackup.qml");
        if (component.status !== Component.Ready) {
            console.log("FAIL ConfigBackup.qml を読めない :: " + component.errorString());
            Qt.quit();
            return;
        }
        test.page = component.createObject(test.contentItem, {
            cfg_sets: test.originalJson,
            cfg_buttons: "[]",
            cfg_columns: 3,
            // 試験では日本語表示を固定する
            cfg_language: "jp"
        });
        test.page.width = test.width;
        test.page.height = test.height;
        runTimer.start();
    }

    function runStep() {
        runTimer.stop();
        switch (step) {
        case 0:
            var b1 = buttonByText("書き出す(~/wiz_combt_buttons.json)");
            ok_check("書き出しボタンがある", b1 !== null);
            b1.clicked();
            waitForStatus("書き出しが成功する", function() {
                ok(test.findStatus().indexOf("書き出しました") === 0, "状態表示: " + test.findStatus());
            });
            break;
        case 1:
            // ファイルの中身を確かめる
            homeProbe.run("bash -c 'printf %s \"$HOME\"'", function(out) {
                var xhr = new XMLHttpRequest();
                xhr.open("GET", "file://" + out + "/wiz_combt_buttons.json");
                xhr.onreadystatechange = function() {
                    if (xhr.readyState !== XMLHttpRequest.DONE) {
                        return;
                    }
                    check("書き出したファイルにボタン一覧がある", function() {
                        ok(xhr.responseText === test.originalJson, "内容一致");
                    });
                    // 読み込み試験のために、今は別の内容に差し替えておく
                    test.page.cfg_sets = test.otherJson;
                    test.next();
                };
                xhr.send();
            });
            break;
        case 2:
            var b2 = buttonByText("書き出したものから読み込む");
            ok_check("読み込みボタンがある", b2 !== null);
            b2.clicked();
            waitForStatus("読み込みで元の内容に戻る", function() {
                ok(test.findStatus().indexOf("読み込みました") >= 0, "状態表示: " + test.findStatus());
                ok(test.page.cfg_sets === test.originalJson, "内容が復元される");
            });
            break;
        case 3:
            test.finish();
            break;
        }
    }

    function ok_check(what, value) {
        if (!value) {
            console.log("FAIL " + what);
            test.failed++;
            test.finish();
        }
    }

    function finish() {
        console.log((test.failed === 0 ? "ALL PASSED" : "FAILED")
                    + " (" + test.passed + " passed, " + test.failed + " failed)");
        Qt.quit();
    }

    // ホームフォルダの場所を知るための実行(試験専用)
    P5Support.DataSource {
        id: homeProbe

        engine: "executable"
        connectedSources: []
        property var callback: null

        function run(command, callback) {
            homeProbe.callback = callback;
            connectSource(command);
        }

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (homeProbe.callback) {
                homeProbe.callback(data["stdout"] || "");
            }
        }
    }

    Timer {
        interval: 20000
        running: true
        onTriggered: {
            console.log("TIMEOUT (step=" + test.step + ", passed=" + test.passed + ", failed=" + test.failed + ")");
            Qt.quit();
        }
    }
}
