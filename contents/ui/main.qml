import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "../code/Commands.js" as Commands

// wiz コマンドボタンのウィジェット本体。設定からボタン一覧を読み、クリックでコマンドを実行する
PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    // 設定の buttons はJSON文字列
    readonly property var buttonData: Commands.parseButtons(Plasmoid.configuration.buttons)
    readonly property var buttons: buttonData.buttons
    readonly property string loadError: buttonData.error
    // 列数。ボタンが少ないときは列を減らす
    readonly property int gridColumns: buttons.length === 0 ? 1 : Math.max(1, Math.min(Plasmoid.configuration.columns, buttons.length))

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
        runner.run(entry.command, function(result) {
            // 何もしない。コマンド自身の動き(アプリが開く、通知が出る)で結果を伝える
        });
    }
}
