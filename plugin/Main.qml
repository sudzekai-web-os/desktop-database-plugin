pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import linctrl_desktop
import "pages"

ColumnLayout {
    id: root
    property var serverRoot: null
    readonly property var webClient: serverRoot?.webClient ?? null
    readonly property var server: ApplicationService.currentServer
    readonly property string address: server?.address ?? ""
    readonly property string token: server?.session.jwt ?? ""
    property int tab: 0
    property string query: ""
    property bool ready: false
    spacing: 12

    function resetContext() {
        ready = false;
        search.clear();
        query = "";
        Qt.callLater(function() { root.ready = root.token.length > 0; });
    }
    onServerChanged: resetContext()
    onAddressChanged: resetContext()
    onTokenChanged: resetContext()
    Component.onCompleted: resetContext()

    RowLayout {
        Layout.fillWidth: true
        AppHeading { text: "База данных"; Layout.fillWidth: true }
        AppText { text: root.server?.name ?? ""; elementStyle: Styles.currentTheme.text.muted }
    }

    Flow {
        Layout.fillWidth: true
        Layout.preferredHeight: childrenRect.height
        spacing: 8
        Repeater {
            model: ["Пользователи", "История", "Роли"]
            delegate: AppButton {
                required property int index
                required property string modelData
                text: modelData
                elementStyle: root.tab === index ? Styles.currentTheme.button.primary : Styles.currentTheme.button.secondary
                onClicked: {
                    root.tab = index;
                    search.clear();
                    root.query = "";
                }
            }
        }
    }
    AppTextInput {
        id: search
        Layout.fillWidth: true
        placeholderText: root.tab === 0 ? "Поиск пользователей…" : root.tab === 1 ? "Поиск по истории…" : "Поиск ролей…"
        enabled: root.ready
        onTextChanged: debounce.restart()
    }
    Timer { id: debounce; interval: 250; onTriggered: root.query = search.text.trim() }
    AppText {
        visible: !root.ready
        text: "Войдите на сервер, чтобы открыть базу данных."
    }
    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        active: root.ready
        sourceComponent: root.tab === 0 ? users : root.tab === 1 ? history : roles
    }
    Component { id: users; Users { webClient: root.webClient; searchText: root.query } }
    Component { id: history; History { webClient: root.webClient; searchText: root.query } }
    Component { id: roles; Roles { webClient: root.webClient; searchText: root.query } }
}
