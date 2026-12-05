import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import "../../code/Commands.js" as Commands
import "../../code/Strings.js" as Strings

// 設定ダイアログの「バックアップ」ページ。
// ボタンの構造化データ(JSON)をホームフォルダに書き出し、読み込んで戻す。
// 周期バックアップ(世代管理)と、変更時の自動上書きもここで設定する
KCM.SimpleKCM {
    id: page

    property string cfg_buttons
    property string cfg_sets
    property int cfg_columns
    property string cfg_language: "auto"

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

    function tr(key) {
        var args = [Strings.resolveLang(page.cfg_language, Qt.locale().name), key]
            .concat(Array.prototype.slice.call(arguments, 1));
        return Strings.tr.apply(null, args);
    }

    function setStatus(text, isError) {
        statusLabel.text = text;
        statusLabel.color = isError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor;
    }

    // 現在のセット構造(5セット全部)をファイルに書き出す。日時付きのバックアップも同時に作る
    function exportJson() {
        page.exportSeq++;
        var d = Commands.parseSets(page.cfg_sets, page.cfg_buttons);
        var command = "f=" + page.exportPath + "; "
            + "printf '%s' " + Commands.shellQuote(Commands.serializeSets(d.active, d.sets)) + " > \"$f\"; "
            + "cp -f \"$f\" \"$HOME/wiz_combt_buttons_$(date +%Y%m%d-%H%M%S).json\"";
        runner.run(Commands.buildSource(command, page.exportSeq), function(result) {
            if (Commands.isOk(result)) {
                page.setStatus(page.tr("exportOk"), false);
            } else {
                page.setStatus(page.tr("exportFail").replace("%1", Commands.summaryLine(result)), true);
            }
        });
    }

    // 書き出したファイルを読み込み、セット構造を戻す。
    // 旧形式(ボタン配列だけ)のファイルは「セット1への取り込み」として扱う
    function importJson() {
        page.exportSeq++;
        runner.run(Commands.buildSource("cat " + page.exportPath, page.exportSeq), function(result) {
            if (!Commands.isOk(result)) {
                page.setStatus(page.tr("importFail").replace("%1", Commands.summaryLine(result)), true);
                return;
            }
            var parsed = Commands.parseSets(result.stdout, "");
            var detail = "";
            if (parsed.errorId !== "") {
                detail = parsed.errorId === "parseFailed"
                    ? page.tr("errParse").replace("%1", parsed.errorDetail)
                    : page.tr("errNotList");
                page.setStatus(page.tr("importBad").replace("%1", detail), true);
                return;
            }
            var total = 0;
            for (var i = 0; i < parsed.sets.length; i++) {
                total += parsed.sets[i].length;
            }
            if (total === 0) {
                page.setStatus(page.tr("importEmpty"), true);
                return;
            }
            // ボタンページは設定ダイアログが値を渡してくれるので、cfg_sets を差し替えるだけで戻る
            page.cfg_sets = Commands.serializeSets(parsed.active, parsed.sets);
            page.setStatus(page.tr("importOk").replace("%1", total), false);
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
            text: page.tr("backupIntro")
        }

        QQC2.CheckBox {
            // 設定ダイアログを閉じた時点で、安定版ファイルに自動上書きする
            text: page.tr("autoExportCb")
            checked: page.cfg_backupAuto
            onToggled: page.cfg_backupAuto = checked
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        QQC2.CheckBox {
            // 周期バックアップ。間隔・時刻・世代数は下の欄で決める
            text: page.tr("cycleCb")
            checked: page.cfg_cycleEnabled
            onToggled: page.cfg_cycleEnabled = checked
        }

        RowLayout {
            Layout.fillWidth: true
            enabled: page.cfg_cycleEnabled

            QQC2.Label {
                text: page.tr("cycleInterval")
            }

            QQC2.SpinBox {
                from: 1
                to: 30
                value: page.cfg_cycleDays
                onValueModified: page.cfg_cycleDays = value
            }

            QQC2.Label {
                text: page.tr("cycleDaysTime")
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
                text: page.tr("cycleGenerations")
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
            text: page.tr("cycleDesc")
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        QQC2.Button {
            icon.name: "document-export"
            text: page.tr("exportBtnBackup")
            onClicked: page.exportJson()
        }

        QQC2.Button {
            icon.name: "document-import"
            text: page.tr("importBtn")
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
        text: page.tr("backupFooter")
    }
}
