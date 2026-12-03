import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import "../../code/Commands.js" as Commands

// 設定ダイアログの「バックアップ」ページ。
// ボタンの構造化データ(JSON)をホームフォルダに書き出し、読み込んで戻す
KCM.SimpleKCM {
    id: page

    property string cfg_buttons
    property int cfg_columns

    // バックアップの動きの設定(main.xml の各項目に対応)
    property bool cfg_backupAuto
    property bool cfg_cycleEnabled
    property int cfg_cycleDays
    property int cfg_cycleHour
    property int cfg_cycleMinute
    property int cfg_generations

    // 書き出し・読み込みの連番(実行の識別子に使う)
    property int exportSeq: 0

    readonly property string exportPath: "$HOME/wiz_combt_buttons.json"

    function setStatus(text, isError) {
        statusLabel.text = text;
        statusLabel.color = isError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor;
    }

    // 現在のボタン一覧をファイルに書き出す。日時付きのバックアップも同時に作る
    function exportJson() {
        page.exportSeq++;
        var command = "f=" + page.exportPath + "; "
            + "printf '%s' " + Commands.shellQuote(page.cfg_buttons) + " > \"$f\"; "
            + "cp -f \"$f\" \"$HOME/wiz_combt_buttons_$(date +%Y%m%d-%H%M%S).json\"";
        runner.run(Commands.buildSource(command, page.exportSeq), function(result) {
            if (Commands.isOk(result)) {
                page.setStatus("書き出しました: ~/wiz_combt_buttons.json(日時付きの控えも作成)", false);
            } else {
                page.setStatus("書き出せませんでした: " + Commands.summaryLine(result), true);
            }
        });
    }

    // 書き出したファイルを読み込み、ボタン一覧を戻す
    function importJson() {
        page.exportSeq++;
        runner.run(Commands.buildSource("cat " + page.exportPath, page.exportSeq), function(result) {
            if (!Commands.isOk(result)) {
                page.setStatus("読み込めませんでした: " + Commands.summaryLine(result), true);
                return;
            }
            var parsed = Commands.parseButtons(result.stdout);
            if (parsed.error !== "") {
                page.setStatus("読み込み先の内容に問題があります: " + parsed.error, true);
                return;
            }
            if (parsed.buttons.length === 0) {
                page.setStatus("読み込み先にボタンがありません", true);
                return;
            }
            // ボタンページは設定ダイアログが値を渡してくれるので、cfg_buttons を差し替えるだけで戻る
            page.cfg_buttons = Commands.serializeButtons(parsed.buttons);
            page.setStatus(parsed.buttons.length + " 件のボタンを読み込みました。OK・適用で保存されます", false);
        });
    }

    // 設定ページからもコマンドを実行できるようにする
    P5Support.DataSource {
        id: runner

        engine: "executable"
        connectedSources: []
        property var callback: null

        function run(command, callback) {
            runner.callback = callback;
            connectSource(command);
        }

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            if (runner.callback) {
                runner.callback({
                    exitCode: data["exit code"],
                    exitStatus: data["exit status"],
                    stdout: data["stdout"] || "",
                    stderr: data["stderr"] || ""
                });
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Kirigami.Theme.disabledTextColor
            text: "ボタンの定義(名前・種類・色・内容)をホームフォルダの JSON に書き出したり、書き出したものから戻したりできます"
        }

        QQC2.CheckBox {
            // 設定ダイアログを閉じた時点で、安定版ファイルに自動上書きする
            text: "変更したら自動で書き出す(~/wiz_combt_buttons.json に上書き)"
            checked: page.cfg_backupAuto
            onToggled: page.cfg_backupAuto = checked
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        QQC2.CheckBox {
            // 周期バックアップ。間隔・時刻・世代数は下の欄で決める
            text: "周期でバックアップする(日時の付いたファイルを世代管理)"
            checked: page.cfg_cycleEnabled
            onToggled: page.cfg_cycleEnabled = checked
        }

        RowLayout {
            Layout.fillWidth: true
            enabled: page.cfg_cycleEnabled

            QQC2.Label {
                text: "間隔:"
            }

            QQC2.SpinBox {
                from: 1
                to: 30
                value: page.cfg_cycleDays
                onValueModified: page.cfg_cycleDays = value
            }

            QQC2.Label {
                text: "日ごと 時刻:"
            }

            QQC2.SpinBox {
                from: 0
                to: 23
                value: page.cfg_cycleHour
                onValueModified: page.cfg_cycleHour = value
            }

            QQC2.Label {
                text: ":"
            }

            QQC2.SpinBox {
                from: 0
                to: 59
                value: page.cfg_cycleMinute
                onValueModified: page.cfg_cycleMinute = value
            }

            QQC2.Label {
                text: "世代数:"
            }

            QQC2.SpinBox {
                from: 1
                to: 30
                value: page.cfg_generations
                onValueModified: page.cfg_generations = value
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Kirigami.Theme.disabledTextColor
            font: Kirigami.Theme.smallFont
            text: "周期は「最後の周期バックアップの翌日から指定日数後の、指定した時刻」に取ります。指定時刻に PC が止まっていても、ウィジェットが 5 分おき(起動直後にも)確認して、時刻を過ぎていれば起動してすぐ取ります。世代数を超えた古いファイルは自動で消します"
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        QQC2.Button {
            icon.name: "document-export"
            text: "書き出す(~/wiz_combt_buttons.json)"
            onClicked: page.exportJson()
        }

        QQC2.Button {
            icon.name: "document-import"
            text: "書き出したものから読み込む"
            onClicked: page.importJson()
        }

        QQC2.Label {
            id: statusLabel

            objectName: "backupStatus"
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
    }

    footer: QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Kirigami.Theme.disabledTextColor
        font: Kirigami.Theme.smallFont
        text: "書き出すたびに、日時付きの控え(wiz_combt_buttons_日時.json)もホームフォルダに作ります。読み込みは ~/wiz_combt_buttons.json から行います"
    }
}
