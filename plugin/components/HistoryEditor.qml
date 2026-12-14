import QtQuick
import linctrl_desktop
import QtQuick.Controls.Basic
import QtQuick.Layouts

AppDialog {
    id: root
    width: 520
    title: record ? "Изменение записи истории" : "Создание записи истории"
    property var record: null
    property string validationError: ""
    property string serverError: ""
    signal submitted(var record, var body)

    function start(item) {
        record = item;
        validationError = "";
        userId.text = item ? String(item.userId) : "";
        date.text = item ? item.dateTime : "";
        action.text = item ? item.action : "";
        summary.text = item ? item.summary : "";
        open();
    }
    function submit() {
        validationError = "";
        const id = Number(userId.text.trim());
        if (!/^[1-9][0-9]*$/.test(userId.text.trim()) || !Number.isSafeInteger(id) || !action.text.trim() || !summary.text.trim()) {
            validationError = "Укажите ID пользователя, действие и описание.";
            return;
        }
        const body = {userId: id, action: action.text.trim(), summary: summary.text.trim()};
        const value = date.text.trim();
        if (value) {
            if (!/Z$/i.test(value) || isNaN(Date.parse(value))) {
                validationError = "Укажите время UTC, например 2026-12-03T10:30:00Z.";
                return;
            }
            body.dateTime = value;
        }
        submitted(record, body);
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 10
        enabled: !root.busy
        AppTextInput { id: userId; Layout.fillWidth: true; placeholderText: "ID пользователя" }
        AppTextInput { id: date; Layout.fillWidth: true; placeholderText: "Время UTC (необязательно)" }
        AppTextInput { id: action; Layout.fillWidth: true; placeholderText: "Действие" }
        TextArea {
            id: summary
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            padding: 10
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            font.family: Styles.currentTheme.fontFamily
            font.pixelSize: Styles.currentTheme.fontSize
            color: Styles.currentTheme.foregroundColor
            placeholderTextColor: Styles.currentTheme.placeholderColor
            selectionColor: Styles.currentTheme.selectionColor
            selectedTextColor: Styles.currentTheme.selectedTextColor
            placeholderText: "Описание"
            background: Rectangle {
                radius: Styles.currentTheme.borderRadius
                color: Styles.currentTheme.surfaceColor
                border.color: summary.activeFocus ? Styles.currentTheme.primaryColor : Styles.currentTheme.borderColor
            }
        }
        AppText {
            Layout.fillWidth: true
            text: root.validationError || root.serverError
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
            enabled: !root.busy
            elementStyle: Styles.currentTheme.button.primary
            onClicked: root.submit()
        }
    }
}
