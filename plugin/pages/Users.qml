import linctrl_desktop
import QtQuick
import QtQuick.Window
import "../components"
import "../UserPresentation.js" as UsersUi

RecordsPage {
    id: root
    property string version: ""
    resource: "users"
    editable: administrator
    canChange: row => root.editable && String(row.username).toLocaleLowerCase() !== root.username.toLocaleLowerCase()
        && String(row.username).toLocaleLowerCase() !== "linctrl_user"
    canDelete: row => root.canChange(row) && row.isBlocked !== true && UsersUi.supportsBlocking(root.version)
    deleteLabel: "Заблокировать"
    deleteQuestion: "Заблокировать пользователя? Вход в его учётную запись станет недоступен."
    rowLabel: row => row.username
    secondaryLabel: row => UsersUi.roleLabel(row.roleName)
    details: row => [
        {label: "Роль", value: UsersUi.roleLabel(row.roleName) || "—"},
        {label: "Статус", value: row.isBlocked === true ? "Заблокирован" : row.isBlocked === false ? "Активен" : "—"}
    ]
    AppRequest { webClient: root.webClient; id: versionRequest }
    Component.onCompleted: versionRequest.send("GET", "/database/version", null, data => root.version = String(data))
    onEditRequested: record => editor.start(record)
    UserEditor {
        webClient: root.webClient
        id: editor
        transientParent: root.Window.window
        busy: root.mutationBusy
        serverError: root.mutationError
        blockingSupported: UsersUi.supportsBlocking(root.version)
        onSubmitted: (record, body) => root.save(record, body, () => editor.close())
    }
}
