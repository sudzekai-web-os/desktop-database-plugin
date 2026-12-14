import QtQuick
import QtQuick.Window
import "../components"

RecordsPage {
    id: root
    resource: "history"
    editable: administrator
    canChange: row => root.editable
    canDelete: row => root.editable
    rowLabel: row => row.action
    secondaryLabel: row => row.dateTime || ""
    details: row => [
        {label: "Пользователь", value: "#" + row.userId},
        {label: "Время (UTC)", value: row.dateTime},
        {label: "Описание", value: row.summary}
    ]
    onEditRequested: record => editor.start(record)
    HistoryEditor {
        id: editor
        transientParent: root.Window.window
        busy: root.mutationBusy
        serverError: root.mutationError
        onSubmitted: (record, body) => root.save(record, body, () => editor.close())
    }
}
