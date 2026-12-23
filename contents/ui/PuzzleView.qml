pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view
    required property PuzzleController puzzle

    Layout.preferredWidth: 22 * Kirigami.Units.gridUnit
    Layout.preferredHeight: 26 * Kirigami.Units.gridUnit

    spacing: Kirigami.Units.smallSpacing

    Board {
        id: board
        objectName: "board"
        Layout.leftMargin: Kirigami.Units.smallSpacing * 2
        Layout.rightMargin: Layout.leftMargin
        opponentMove: view.puzzle.opponentMove
        rejectedSquare: view.puzzle.selectedSquare ? "" : view.puzzle.rejectedSquare
        Layout.fillWidth: true
        Layout.fillHeight: true
        enabled: view.puzzle.canPlay
        fen: view.puzzle.displayedFen
        blackAtBottom: view.puzzle.startFen.split(" ")[1] === "b"
        selectedSquare: view.puzzle.selectedSquare
        onSquareClicked: coordinate => {
            const fromSquare = view.puzzle.selectedSquare
            if (selectable(coordinate)) {
                view.puzzle.selectedSquare = fromSquare === coordinate ? "" : coordinate
                return
            }

            view.puzzle.selectedSquare = ""
            if (fromSquare)
                view.puzzle.play(fromSquare + coordinate)
        }
    }

    Controls.Label {
        Layout.alignment: Qt.AlignHCenter
        objectName: "feedback"
        // Keep the label in the layout so feedback never shifts the board.
        font.bold: true
        text: view.puzzle.promotion ? qsTr("Promote to…")
            : board.threat?.mate ? qsTr("Checkmate!")
            : board.threat && view.puzzle.solved ? qsTr("Check! Solved!")
            : board.threat && view.puzzle.retry && !view.puzzle.selectedSquare ? qsTr("Check! Try again")
            : board.threat && !view.puzzle.canPlay ? qsTr("Check!")
            : board.threat ? (board.blackAtBottom ? qsTr("Black in check!") : qsTr("White in check!"))
            : view.puzzle.solved ? qsTr("Solved!")
            : view.puzzle.retry && !view.puzzle.selectedSquare ? qsTr("Try again")
            : !view.puzzle.canPlay ? qsTr("Good move!")
            : board.blackAtBottom ? qsTr("Black to move") : qsTr("White to move")
    }

    RowLayout {
        visible: !!view.puzzle.promotion
        Layout.alignment: Qt.AlignHCenter
        Repeater {
            model: [qsTr("Queen"), qsTr("Rook"), qsTr("Bishop"), qsTr("Knight")]
            delegate: Controls.Button {
                id: choice
                required property int index
                required property string modelData
                objectName: "promote-" + "qrbn"[index]
                Accessible.name: modelData
                Controls.ToolTip.visible: hovered
                Controls.ToolTip.text: modelData
                contentItem: Image {
                    source: "../images/" + (board.blackAtBottom ? "black-" : "white-")
                        + board.names["qrbn"[choice.index]] + ".svg"
                    sourceSize: Qt.size(26, 26)
                    fillMode: Image.PreserveAspectFit
                }
                onClicked: view.puzzle.choosePromotion("qrbn"[index])
            }
        }
        Controls.Button {
            icon.name: "dialog-cancel"
            Accessible.name: qsTr("Cancel")
            onClicked: view.puzzle.promotion = ""
        }
    }

    RowLayout {
        visible: !view.puzzle.promotion
        id: actions
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Kirigami.Units.smallSpacing * 2
        enabled: !view.puzzle.loading

        Repeater {
            model: ["daily", "next"]
            delegate: Controls.Button {
                required property string modelData
                readonly property bool activeMode: view.puzzle.requestedMode === modelData
                Layout.fillWidth: true
                display: actions.width < 20 * Kirigami.Units.gridUnit ? Controls.AbstractButton.IconOnly : Controls.AbstractButton.TextBesideIcon
                Controls.ToolTip.visible: hovered && display === Controls.AbstractButton.IconOnly
                Controls.ToolTip.text: text
                icon.name: modelData === "daily" ? "view-calendar-day" : "media-playlist-shuffle"
                text: activeMode && view.puzzle.loading ? qsTr("Loading…")
                    : activeMode && view.puzzle.loadError ? qsTr("Retry")
                    : modelData === "daily" ? qsTr("Daily puzzle") : qsTr("Random")
                onClicked: view.puzzle.loadPuzzle(modelData)
            }
        }
    }

    Controls.Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: view.puzzle.loadError !== ""
        text: view.puzzle.loadError || " "
    }
}
