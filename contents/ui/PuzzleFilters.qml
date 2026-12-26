pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Puzzles.js" as Puzzles

RowLayout {
    id: panel
    required property PuzzleController puzzle
    Layout.leftMargin: Kirigami.Units.smallSpacing * 2
    Layout.rightMargin: Layout.leftMargin

    Controls.ComboBox {
        id: ratings
        objectName: "ratingFilter"
        readonly property var ranges: [[0, 0], [0, 1199], [1200, 1599], [1600, 1999], [2000, 0]]
        Layout.fillWidth: true
        Accessible.name: qsTr("Difficulty")
        model: [qsTr("Any rating"), qsTr("Below 1200"), "1200–1599", "1600–1999", qsTr("2000 and up")]
        currentIndex: ranges.findIndex(range => range[0] === panel.puzzle.minRating && range[1] === panel.puzzle.maxRating)
        onActivated: index => panel.puzzle.setFilters(ranges[index][0], ranges[index][1], panel.puzzle.theme)
    }

    Controls.ComboBox {
        objectName: "themeFilter"
        readonly property var names: ["", ...Puzzles.themes(panel.puzzle.offlinePuzzles)]
        Layout.fillWidth: true
        Accessible.name: qsTr("Theme")
        model: names.map(name => name ? Puzzles.themeLabel(name) : qsTr("Any theme"))
        currentIndex: names.indexOf(panel.puzzle.theme)
        onActivated: index => panel.puzzle.setFilters(panel.puzzle.minRating, panel.puzzle.maxRating, names[index])
    }

    Controls.ToolButton {
        objectName: "clearFilters"
        icon.name: "edit-clear-all"
        enabled: panel.puzzle.filtered
        Accessible.name: qsTr("Clear filters")
        Controls.ToolTip.visible: hovered
        Controls.ToolTip.text: Accessible.name
        onClicked: panel.puzzle.setFilters(0, 0, "")
    }
}
