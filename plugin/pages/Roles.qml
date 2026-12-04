import QtQuick
import "../components"
import "../UserPresentation.js" as UsersUi

RecordsPage {
    resource: "roles"
    paginated: false
    rowLabel: row => UsersUi.roleLabel(row.name)
    details: row => [{label: "Название", value: row.name}]
}
