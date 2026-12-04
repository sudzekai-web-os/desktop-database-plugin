pragma ComponentBehavior: Bound
import QtQuick
import linctrl_desktop
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../DatabaseApi.js" as Api

ColumnLayout {
    id: root
    property var webClient: null
    required property string resource
    required property var rowLabel
    required property var details
    property var secondaryLabel: row => ""
    property var canChange: row => false
    property var canDelete: row => false
    property bool editable: false
    property bool paginated: true
    property string deleteLabel: "Удалить"
    property string deleteQuestion: "Удалить запись?"
    property string searchText: ""
    property var rows: []
    property var shownRows: []
    property int offset: 0
    property int revision: 0
    property int pageSize: 50
    property bool hasMore: true
    property bool searching: false
    property string listError: ""
    property string mutationError: ""
    readonly property bool busy: listRequest.busy || mutationRequest.busy
    readonly property bool mutationBusy: mutationRequest.busy
    readonly property bool administrator: listRequest.administrator
    readonly property string username: listRequest.username
    signal editRequested(var record)
    spacing: 10

    AppRequest { webClient: root.webClient; id: listRequest }
    AppRequest { webClient: root.webClient; id: mutationRequest }
    Timer { id: refill; interval: 40; onTriggered: root.maybeLoadMore() }

    function matches(row) {
        const query = root.searchText.toLocaleLowerCase();
        if (!query) return true;
        const values = [row.id, root.rowLabel(row), root.secondaryLabel(row)];
        for (const field of root.details(row)) values.push(field.value);
        return values.some(value => String(value ?? "").toLocaleLowerCase().includes(query));
    }
    function applyFilter() {
        shownRows = rows.filter(row => matches(row));
        searching = searchText.length > 0 && hasMore;
        refill.restart();
    }
    onSearchTextChanged: {
        applyFilter();
        cards.positionViewAtBeginning();
    }
    function reload() {
        revision++;
        listRequest.cancel();
        listError = "";
        rows = [];
        shownRows = [];
        offset = 0;
        hasMore = true;
        cards.positionViewAtBeginning();
        loadMore();
    }
    function maybeLoadMore() {
        if (hasMore && !busy && !listError
            && (shownRows.length === 0 || cards.contentHeight <= cards.height + 160
                || cards.contentY + cards.height >= cards.originY + cards.contentHeight - 160))
            loadMore();
    }
    function loadMore() {
        if (!hasMore || busy) return;
        listError = "";
        const ticket = revision;
        listRequest.send("GET", Api.listPath(resource, paginated ? pageSize : 0, offset), null, data => {
            if (ticket !== root.revision) return;
            const items = Api.records(data);
            if (items === null) {
                root.listError = "Сервер вернул неожиданный формат списка.";
                return;
            }
            const ids = new Set(root.rows.map(row => String(row.id)));
            const combined = root.rows.slice();
            for (const item of items) {
                if (!ids.has(String(item.id))) {
                    combined.push(item);
                    ids.add(String(item.id));
                }
            }
            root.offset += items.length;
            root.hasMore = root.paginated && items.length === root.pageSize;
            root.rows = combined;
            root.applyFilter();
        }, message => root.listError = message);
    }
    function edit(record) {
        mutationError = "";
        if (!record) { editRequested(null); return; }
        mutationRequest.send("GET", Api.path(resource, record.id), null, data => {
            if (data && root.canChange(data)) root.editRequested(data);
        }, message => root.listError = message);
    }
    function save(record, body, completed) {
        if (mutationBusy || !editable || (record && !canChange(record))) return;
        mutationError = "";
        mutationRequest.send(record ? "PUT" : "POST", Api.path(resource, record ? record.id : undefined), body, () => {
            completed();
            root.reload();
        }, message => root.mutationError = message);
    }
    Component.onCompleted: reload()
    Component.onDestruction: { listRequest.cancel(); mutationRequest.cancel(); }

    RowLayout {
        Layout.fillWidth: true
        AppText {
            Layout.fillWidth: true
            text: root.searchText ? "Найдено: " + root.shownRows.length + (root.hasMore ? " · поиск продолжается при прокрутке" : "")
                : "Загружено: " + root.rows.length
            elementStyle: Styles.currentTheme.text.muted
        }
        AppButton { elementStyle: Styles.currentTheme.button.secondary; text: "Обновить"; enabled: !root.mutationBusy; onClicked: root.reload() }
        AppButton {
            visible: root.editable
            text: "Добавить"
            enabled: !root.busy
            elementStyle: Styles.currentTheme.button.secondary
            onClicked: root.edit(null)
        }
    }
    AppText {
        Layout.fillWidth: true
        visible: text.length > 0
        text: root.listError
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        elementStyle: Styles.currentTheme.text.danger
    }
    ListView {
        id: cards
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 10
        boundsBehavior: Flickable.StopAtBounds
        model: root.shownRows
        onContentYChanged: refill.restart()
        onHeightChanged: refill.restart()
        onContentHeightChanged: refill.restart()
        ScrollBar.vertical: ScrollBar {}
        delegate: AppCard {
            id: card
            required property var modelData
            width: ListView.view.width
            contentItem: ColumnLayout {
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    AppSubHeading {
                        Layout.fillWidth: true
                        text: root.rowLabel(card.modelData)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                    }
                    AppText { text: "#" + card.modelData.id; elementStyle: Styles.currentTheme.text.muted }
                }
                Repeater {
                    model: root.details(card.modelData)
                    delegate: AppText {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label + ": " + String(modelData.value ?? "—")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        elementStyle: Styles.currentTheme.text.muted
                    }
                }
                RowLayout {
                    visible: root.canChange(card.modelData) || root.canDelete(card.modelData)
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    AppButton {
                        text: "Изменить"
                        visible: root.canChange(card.modelData)
                        enabled: !root.busy
                        onClicked: root.edit(card.modelData)
                    }
                    AppButton {
                        text: root.deleteLabel
                        visible: root.canDelete(card.modelData)
                        enabled: !root.busy
                        elementStyle: Styles.currentTheme.button.danger
                        onClicked: {
                            confirmation.record = card.modelData;
                            root.mutationError = "";
                            confirmation.open();
                        }
                    }
                }
            }
        }
        footer: Item {
            width: cards.width
            height: 72
            RowLayout {
                anchors.centerIn: parent
                BusyIndicator { running: listRequest.busy; visible: running; implicitWidth: 24; implicitHeight: 24 }
                AppText {
                    text: listRequest.busy ? "Загрузка…" : root.listError ? "Загрузка остановлена"
                        : root.shownRows.length === 0 ? (root.hasMore ? "Ищем записи…" : "Записи не найдены")
                        : root.hasMore ? "Прокрутите вниз для продолжения" : "Все записи загружены"
                    elementStyle: Styles.currentTheme.text.muted
                }
                AppButton { visible: root.listError.length > 0; text: "Повторить"; enabled: !root.busy; onClicked: root.loadMore() }
            }
        }
    }
    AppDialog {
        id: confirmation
        property var record: null
        transientParent: root.Window.window
        title: root.deleteLabel
        busy: root.mutationBusy
        AppText { Layout.fillWidth: true; text: root.deleteQuestion; wrapMode: Text.Wrap }
        AppText {
            Layout.fillWidth: true
            text: root.mutationError
            visible: text.length > 0
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            elementStyle: Styles.currentTheme.text.danger
        }
        bottomAreaContent: RowLayout {
            AppButton { text: "Отмена"; enabled: !root.mutationBusy; onClicked: confirmation.close() }
            AppButton {
                text: root.mutationBusy ? "Сохранение…" : root.deleteLabel
                enabled: !root.mutationBusy
                elementStyle: Styles.currentTheme.button.danger
                onClicked: {
                    if (!confirmation.record || !root.canDelete(confirmation.record)) return;
                    root.mutationError = "";
                    mutationRequest.send("DELETE", Api.path(root.resource, confirmation.record.id), null, () => {
                        confirmation.close();
                        root.reload();
                    }, message => root.mutationError = message);
                }
            }
        }
    }
}
