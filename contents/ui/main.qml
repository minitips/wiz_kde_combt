import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "../code/Commands.js" as Commands
import "../code/Strings.js" as Strings

// wiz コマンドボタンのウィジェット本体。設定からボタン一覧を読み、クリックでコマンドを実行する
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    // 表示言語(設定の language と OS のロケールから決める。未対応言語は English)
    readonly property string lang: Strings.resolveLang(Plasmoid.configuration.language, Qt.locale().name)

    // セット構造(新形式)。sets が空のときは旧 buttons の値をセット1へ移行して読む
    readonly property var setData: Commands.parseSets(Plasmoid.configuration.sets, Plasmoid.configuration.buttons)
    // 表示中(active)のセットのボタン一覧
    readonly property var buttons: setData.sets[setData.active]
    // 設定が壊れているときの文言(言語は表示言語に従う)
    readonly property string loadError: setData.errorId === "parseFailed"
        ? Strings.tr(root.lang, "errParse").replace("%1", setData.errorDetail)
        : setData.errorId === "notList" ? Strings.tr(root.lang, "errNotList") : ""
    // 列数(1行に並べるボタンの個数)
    readonly property int gridColumns: Math.max(1, Plasmoid.configuration.columns)

    // ===== バックアップ設定 =====
    // 変更時の自動上書き
    readonly property bool backupAuto: Plasmoid.configuration.backupAuto
    // 周期バックアップ(間隔と時刻、世代数)
    readonly property bool cycleEnabled: Plasmoid.configuration.cycleEnabled
    readonly property int cycleDays: Math.max(1, Plasmoid.configuration.cycleDays)
    readonly property int cycleHour: Plasmoid.configuration.cycleHour
    readonly property int cycleMinute: Plasmoid.configuration.cycleMinute
    readonly property int generations: Math.max(1, Plasmoid.configuration.generations)
    // 周期バックアップの処理中(二重に走らせないため)
    property bool cycleBusy: false

    // セット構造のJSON(書き換わると自動上書きを判定する)
    readonly property string setsJson: Plasmoid.configuration.sets

    onSetsJsonChanged: {
        if (backupAuto && loadError === "") {
            autoExport();
        }
    }

    // 右クリックメニューからのセット切り替え(active を書き換えるとタイルが入れ替わる)
    function setActive(i) {
        if (i === setData.active) {
            return;
        }
        Plasmoid.configuration.sets = Commands.serializeSets(i, setData.sets);
    }

    // 周期バックアップの確認。5分おきに予定時刻を過ぎていないか見るので、
    // 指定時刻に PC が止まっていても、起動してすぐ取りこぼし分を取れる
    Timer {
        interval: 5 * 60 * 1000
        running: root.cycleEnabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkCycleBackup()
    }

    function autoExport() {
        runner.runShell(Commands.autoExportCommand(Commands.serializeSets(setData.active, setData.sets)), function(result) {
            // 成否の表示はしない(設定を閉じた直後なので静かに済ませる)
        });
    }

    function checkCycleBackup() {
        if (!cycleEnabled || cycleBusy || loadError !== "") {
            return;
        }
        cycleBusy = true;
        runner.runShell("ls -1t \"$HOME\"/wiz_combt_buttons_*.json 2>/dev/null | head -1", function(result) {
            var lastFile = result.stdout.trim();
            if (!Commands.cyclicDue(lastFile, root.cycleDays, root.cycleHour, root.cycleMinute, new Date())) {
                root.cycleBusy = false;
                return;
            }
            var stamp = Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss");
            var command = Commands.cycleBackupCommand(Commands.serializeSets(setData.active, setData.sets), stamp, root.generations);
            runner.runShell(command, function(r) {
                root.cycleBusy = false;
            });
        });
    }

    // デスクトップに置いたときは最初からタイルを並べる。パネルに置いたときはアイコン1個(クリックで並びを開く)
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : null

    compactRepresentation: CompactRepresentation {
    }
    fullRepresentation: FullRepresentation {
    }

    CommandRunner {
        id: runner
    }

    // index 番目のボタンが押された。tile は押されたボタン(結果の表示は今はなし)
    function execute(index, tile) {
        var entry = buttons[index];
        if (!entry || !Commands.isRunnable(entry)) {
            return;
        }
        runner.run(entry, function(result) {
            // 何もしない。コマンド自身の動き(アプリが開く、通知が出る)で結果を伝える
        });
    }
}
