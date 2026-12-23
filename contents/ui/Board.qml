pragma ComponentBehavior: Bound

import QtQuick
import "Chess.js" as Chess
import "Fen.js" as Fen

Item {
    id: board

    property string selectedSquare
    property string fen
    property bool blackAtBottom: false
    readonly property var pieces: Fen.readPlacement(fen)
    property string opponentMove
    property string rejectedSquare
    readonly property var threat: Chess.kingThreat(fen)
    readonly property var targets: Chess.destinations(fen, selectedSquare)
    readonly property var names: ({ k: "king", q: "queen", b: "bishop", n: "knight", r: "rook", p: "pawn" })

    function selectable(square) {
        const piece = pieces[(8 - Number(square[1])) * 8 + square.charCodeAt(0) - 97]
        return !!piece && (piece === piece.toUpperCase()) === (fen.split(" ")[1] === "w")
    }

    signal squareClicked(string coordinate)

    Grid {
        id: squares

        readonly property int squareSize: Math.floor(Math.min(board.width, board.height) / 8)

        anchors.centerIn: parent
        columns: 8

        Repeater {
            model: 64

            Rectangle {
                id: square

                required property int index

                readonly property int row: Math.floor(index / squares.columns)
                readonly property int column: index % squares.columns
                readonly property int positionIndex: board.blackAtBottom ? 63 - index : index
                readonly property string file: "abcdefgh".charAt(positionIndex % squares.columns)
                readonly property string rank: String(8 - Math.floor(positionIndex / squares.columns))
                readonly property string coordinate: file + rank
                readonly property string piece: board.pieces[positionIndex] || ""
                readonly property int labelSize: Math.max(1, Math.min(20, Math.floor(width * 0.16)))
                readonly property int labelInset: Math.floor(width * 0.025)

                width: squares.squareSize
                height: squares.squareSize
                readonly property bool recent: board.opponentMove.slice(0, 2) === coordinate
                                               || board.opponentMove.slice(2, 4) === coordinate
                readonly property bool light: (row + column) % 2 === 0
                objectName: coordinate
                readonly property bool threatened: board.threat !== null && piece === board.threat.king
                readonly property bool mated: threatened && board.threat.mate
                border.width: mated ? Math.ceil(width * 0.06) : 0
                border.color: "#8a1737"
                color: mated ? "#ef627c"
                     : board.rejectedSquare === coordinate ? "#e37c70"
                     : board.selectedSquare === coordinate ? "#edc263"
                     : recent ? (light ? "#efeb94" : "#b9bd59")
                     : light ? "#f3e2c6" : "#b88865"

                TapHandler {
                    onTapped: board.squareClicked(square.coordinate)
                }

                Image {
                    objectName: "checkGlow"
                    anchors.fill: parent
                    source: square.threatened && !square.mated ? "../images/check-glow.svg" : ""
                }

                Image {
                    anchors.centerIn: parent
                    width: square.width * 0.82
                    height: width
                    sourceSize.width: Math.round(width)
                    source: !square.piece ? "" : "../images/"
                            + (square.piece === square.piece.toUpperCase() ? "white-" : "black-")
                            + board.names[square.piece.toLowerCase()] + ".svg"
                }

                Rectangle {
                    visible: board.targets.includes(square.coordinate)
                    anchors.centerIn: parent
                    width: square.width * (square.piece ? 0.95 : 0.28)
                    height: width
                    radius: width / 2
                    color: square.piece ? "transparent" : "#80342a23"
                    border.width: square.piece ? Math.ceil(width * 0.065) : 0
                    border.color: "#95342a23"
                }

                Rectangle {
                    visible: square.mated && square.width >= 18
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: Math.ceil(square.width * 0.32)
                    height: width
                    radius: width / 2
                    color: square.border.color
                    Text {
                        anchors.centerIn: parent
                        text: "#"
                        font.bold: true
                        font.pixelSize: Math.max(1, Math.floor(parent.width * 0.85))
                        color: "white"
                    }
                }

                Text {
                    visible: square.column === 0 && square.width >= 8
                    text: square.rank
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: square.labelInset
                    font.pixelSize: square.labelSize
                    font.bold: true
                    color: square.light ? "#926344" : "#fff2de"
                }

                Text {
                    visible: square.row === 7 && square.width >= 8
                    text: square.file
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: square.labelInset
                    font.pixelSize: square.labelSize
                    font.bold: true
                    color: square.light ? "#926344" : "#fff2de"
                }
            }
        }
    }
}
