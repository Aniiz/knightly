pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls

Controls.ScrollView {
    id: panel
    required property PuzzleController puzzle
    signal opened()

    ListView {
        objectName: "history"
        clip: true
        model: panel.visible ? panel.puzzle.progress.history : []
        delegate: Controls.ItemDelegate {
            required property int index
            required property var modelData
            width: ListView.view.width
            text: [modelData.id, new Date(modelData.played).toLocaleString(Qt.locale(), Locale.ShortFormat),
                   modelData.rating || "", modelData.solved ? qsTr("Solved") : qsTr("Unsolved")]
                  .filter(part => part !== "").join(" · ")
            onClicked: {
                if (panel.puzzle.openHistory(index))
                    panel.opened()
            }
        }

        Controls.Label {
            anchors.centerIn: parent
            visible: parent.count === 0
            text: qsTr("Puzzles you play appear here.")
        }
    }
}
