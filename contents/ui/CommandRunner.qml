import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support
import "../code/Commands.js" as Commands

// コマンドの実行を担う。run() で渡したコマンドは bash で非同期に走り、
// 終わると callback が1回だけ呼ばれる
//   result = { exitCode, exitStatus, stdout, stderr }
Plasma5Support.DataSource {
    id: runner

    engine: "executable"
    connectedSources: []

    // 実行中の件数
    property int running: 0

    // 実行のたびに増える識別子
    property int seq: 0
    // 実行中のソース名 → 受け取るcallback
    property var callbacks: ({})

    function run(button, callback) {
        seq++;
        var source = Commands.runCommand(button, seq);
        callbacks[source] = callback;
        running++;
        connectSource(source);
    }

    // ボタンではなく生のシェルコマンドを走らせる(バックアップ処理で使う)
    function runShell(command, callback) {
        seq++;
        var source = Commands.buildSource(command, seq);
        callbacks[source] = callback;
        running++;
        connectSource(source);
    }

    // 実行が終わった順に来る(開始順ではない)ので、ソース名で対応付ける
    onNewData: (sourceName, data) => {
        // 切り離さないと、このソース名はもう実行できなくなる
        disconnectSource(sourceName);

        var callback = callbacks[sourceName];
        delete callbacks[sourceName];
        running--;

        if (!callback) {
            return;
        }
        callback({
            exitCode: data["exit code"],
            exitStatus: data["exit status"],
            stdout: data["stdout"] || "",
            stderr: data["stderr"] || ""
        });
    }
}
