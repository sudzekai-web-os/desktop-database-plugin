import QtQuick
import linctrl_desktop
import QtQuick.Layouts
import "../DatabaseApi.js" as Api
import "../UserPresentation.js" as UsersUi

AppDialog {
    id: root
    property var webClient: null
    width: 480
    title: record ? "Изменение пользователя" : "Создание пользователя"
    property var record: null
    property var roles: []
    property bool blockingSupported: false
    property string validationError: ""
    property string serverError: ""
    signal submitted(var record, var body)
    onVisibleChanged: {
        if (!visible) {
            password.clear();
            rolesRequest.cancel();
        }
    }
    AppRequest { webClient: root.webClient; id: rolesRequest }

    function loadRoles() {
        rolesRequest.send("GET", "/database/roles", null, data => {
            const items = Api.records(data);
            if (items === null) {
                rolesRequest.error = "Не удалось прочитать список ролей.";
                return;
            }
            root.roles = items;
            role.currentIndex = root.record ? items.findIndex(item => Number(item.id) === Number(root.record.roleId)) : -1;
        });
    }
    function start(item) {
        record = item;
        roles = [];
        validationError = "";
        username.text = item ? item.username : "";
        password.clear();
        role.currentIndex = -1;
        blocked.currentIndex = item?.isBlocked ? 1 : 0;
        open();
        loadRoles();
    }
    function submit() {
        validationError = "";
        if (!username.text.trim() || role.currentIndex < 0 || (!record && !password.text)) {
            validationError = "Укажите имя, роль и пароль нового пользователя. Для существующего пароль необязателен.";
            return;
        }
        const body = {username: username.text.trim(), roleId: root.roles[role.currentIndex].id};
        if (password.text) body.password = password.text;
        if (blockingSupported) body.isBlocked = blocked.currentIndex === 1;
        submitted(record, body);
        password.clear();
    }

    ColumnLayout {
        Layout.fillWidth: true
        enabled: !root.busy
        spacing: 10
        AppTextInput { id: username; Layout.fillWidth: true; placeholderText: "Имя пользователя" }
        AppTextInput {
            id: password
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: root.record ? "Новый пароль (необязательно)" : "Пароль"
        }
        AppText { text: "Роль"; elementStyle: Styles.currentTheme.text.muted }
        AppComboBox {
            id: role
            Layout.fillWidth: true
            model: root.roles.map(item => UsersUi.roleLabel(item.name))
            enabled: !rolesRequest.busy && root.roles.length > 0
            displayText: rolesRequest.busy ? "Загрузка ролей…" : currentIndex < 0 ? "Выберите роль" : currentText
        }
        AppButton { visible: rolesRequest.error.length > 0; text: "Повторить загрузку ролей"; onClicked: root.loadRoles() }
        AppText { visible: root.blockingSupported; text: "Статус"; elementStyle: Styles.currentTheme.text.muted }
        AppComboBox { id: blocked; Layout.fillWidth: true; visible: root.blockingSupported; model: ["Активен", "Заблокирован"] }
        AppText {
            Layout.fillWidth: true
            text: root.validationError || root.serverError || rolesRequest.error
            visible: text.length > 0
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            elementStyle: Styles.currentTheme.text.danger
        }
    }
    bottomAreaContent: RowLayout {
        Layout.fillWidth: true
        AppButton { text: "Отмена"; enabled: !root.busy; onClicked: root.close() }
        Item { Layout.fillWidth: true }
        AppButton {
            text: root.busy ? "Сохранение…" : root.record ? "Сохранить" : "Создать"
            enabled: !root.busy && !rolesRequest.busy && role.currentIndex >= 0
            elementStyle: Styles.currentTheme.button.primary
            onClicked: root.submit()
        }
    }
}
