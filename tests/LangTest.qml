import QtQuick
import QtQuick.Controls as QQC2
import "../contents/ui/config"

// 言語ページ(ConfigLanguage.qml)の試験(tests/run.sh から起動)。
// 設定の言語(auto/jp/us)で選択肢の表示が切り替わり、選ぶと cfg_language に反映されることを確かめる
Window {
    id: test

    visible: true
    width: 700
    height: 500

    property int passed: 0
    property int failed: 0
    property var page: null

    function fail(message) {
        throw new Error(message);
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

    function langCombo() {
        var list = findAll(test.page, function(o) { return o instanceof QQC2.ComboBox; });
        return list.length >= 1 ? list[0] : null;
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

    Component.onCompleted: {
        var component = Qt.createComponent("../contents/ui/config/ConfigLanguage.qml");
        if (component.status !== Component.Ready) {
            console.log("FAIL ConfigLanguage.qml を読めない :: " + component.errorString());
            Qt.quit();
            return;
        }
        // 日本語(jp)で開く
        test.page = component.createObject(test.contentItem, { cfg_language: "jp" });
        test.page.width = test.width;
        test.page.height = test.height;
        runTimer.start();
    }

    Timer {
        id: runTimer

        interval: 500
        running: false
        onTriggered: test.runAll()
    }

    function runAll() {
        var page = test.page;

        check("jp設定では選択肢が日本語", function() {
            var combo = test.langCombo();
            eq(combo.currentIndex, 1, "jp の位置");
            var names = [];
            for (var i = 0; i < combo.count; i++) {
                names.push(combo.textAt(i));
            }
            eq(names[0], "自動(システムに従う)", "auto の表示");
            eq(names[1], "日本語", "jp の表示");
            eq(names[2], "English", "us の表示");
            eq(page.cfg_language, "jp", "cfg_language");
        });

        check("usに切り替えると選択肢が英語になり設定に反映される", function() {
            var combo = test.langCombo();
            combo.activated(2);
            eq(page.cfg_language, "us", "cfg_language");
            eq(combo.textAt(0), "Auto (follow the system)", "auto の表示");
            eq(combo.textAt(1), "Japanese", "jp の表示");
            eq(combo.currentIndex, 2, "us の位置");
        });

        check("autoに戻すとシステム言語に従う", function() {
            var combo = test.langCombo();
            combo.activated(0);
            eq(page.cfg_language, "auto", "cfg_language");
        });

        test.finish();
    }

    function finish() {
        console.log((test.failed === 0 ? "ALL PASSED" : "FAILED")
                    + " (" + test.passed + " passed, " + test.failed + " failed)");
        Qt.quit();
    }

    Timer {
        interval: 15000
        running: true
        onTriggered: {
            console.log("TIMEOUT");
            Qt.quit();
        }
    }
}
