import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "ボタン"
        icon: "utilities-terminal"
        source: "config/ConfigGeneral.qml"
    }

    ConfigCategory {
        name: "バックアップ"
        icon: "document-save"
        source: "config/ConfigBackup.qml"
    }
}
