pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view
    required property PuzzleController puzzle
    property color lightSquare: "#f3e2c6"
    property color darkSquare: "#b88865"
    property bool showHistory: false
    property bool showFilters: false

    Layout.preferredWidth: 22 * Kirigami.Units.gridUnit
    Layout.preferredHeight: 26 * Kirigami.Units.gridUnit

    spacing: Kirigami.Units.smallSpacing

    Board {
        id: board
        objectName: "board"
        visible: !view.showHistory
        lightSquare: view.lightSquare
        darkSquare: view.darkSquare
        hintSquare: view.puzzle.hintSquare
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
        onPieceDropped: (from, to) => {
            view.puzzle.selectedSquare = ""
            view.puzzle.play(from + to)
        }
    }

    PuzzleHistory {
        puzzle: view.puzzle
        visible: view.showHistory
        Layout.fillWidth: true
        Layout.fillHeight: true
        onOpened: view.showHistory = false
    }

    Controls.Label {
        Layout.alignment: Qt.AlignHCenter
        objectName: "feedback"
        visible: !view.showHistory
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
            model: ["daily", "next", "offline"]
            delegate: Controls.Button {
                required property string modelData
                readonly property bool activeMode: view.puzzle.requestedMode === modelData
                Layout.fillWidth: true
                display: actions.width < 20 * Kirigami.Units.gridUnit ? Controls.AbstractButton.IconOnly : Controls.AbstractButton.TextBesideIcon
                Controls.ToolTip.visible: hovered && display === Controls.AbstractButton.IconOnly
                Controls.ToolTip.text: text
                icon.name: modelData === "daily" ? "view-calendar-day"
                    : modelData === "next" ? "media-playlist-shuffle" : "folder-games"
                text: activeMode && view.puzzle.loading ? qsTr("Loading…")
                    : modelData !== "offline" && activeMode && view.puzzle.loadError ? qsTr("Retry")
                    : modelData === "daily" ? qsTr("Daily") : modelData === "next" ? qsTr("Random") : qsTr("Offline")
                objectName: "load-" + modelData
                onClicked: {
                    view.showHistory = false
                    if (modelData === "offline")
                        view.puzzle.loadOffline()
                    else
                        view.puzzle.loadPuzzle(modelData)
                }
            }
        }
    }

    PuzzleFilters {
        puzzle: view.puzzle
        visible: view.showFilters && !view.puzzle.promotion
        Layout.fillWidth: true
    }

    RowLayout {
        visible: !view.puzzle.promotion
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.smallSpacing * 2
        Layout.rightMargin: Layout.leftMargin
        Layout.bottomMargin: Kirigami.Units.smallSpacing

        PuzzleStats {
            puzzle: view.puzzle
            Layout.fillWidth: true
        }

        Controls.ToolButton {
            objectName: "hint"
            icon.name: "help-hint"
            enabled: view.puzzle.canPlay && !view.showHistory
            Accessible.name: qsTr("Hint")
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.text: Accessible.name
            onClicked: view.puzzle.showHint()
        }

        Controls.ToolButton {
            objectName: "showFilters"
            icon.name: "view-filter"
            checkable: true
            checked: view.showFilters
            Accessible.name: qsTr("Filter offline puzzles")
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.text: Accessible.name
            onToggled: view.showFilters = checked
        }

        Controls.ToolButton {
            objectName: "showHistory"
            icon.name: "view-history"
            checkable: true
            checked: view.showHistory
            Accessible.name: qsTr("History")
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.text: Accessible.name
            onToggled: view.showHistory = checked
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
