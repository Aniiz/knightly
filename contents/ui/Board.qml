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
    property string hintSquare
    property color lightSquare: "#f3e2c6"
    property color darkSquare: "#b88865"
    property string dragFrom
    property point dragPoint
    readonly property var threat: Chess.kingThreat(fen)
    readonly property var targets: Chess.destinations(fen, dragFrom || selectedSquare)
    readonly property var names: ({ k: "king", q: "queen", b: "bishop", n: "knight", r: "rook", p: "pawn" })

    function pieceAt(square) {
        return pieces[(8 - Number(square[1])) * 8 + square.charCodeAt(0) - 97] || ""
    }

    function selectable(square) {
        const piece = pieceAt(square)
        return !!piece && (piece === piece.toUpperCase()) === (fen.split(" ")[1] === "w")
    }

    function pieceSource(piece) {
        return !piece ? "" : "../images/" + (piece === piece.toUpperCase() ? "white-" : "black-")
            + names[piece.toLowerCase()] + ".svg"
    }

    function luminance(tone) {
        return 0.299 * tone.r + 0.587 * tone.g + 0.114 * tone.b
    }

    // Black pieces disappear on very dark squares, so mix those colors with white.
    function readable(tone) {
        const level = luminance(tone)
        const mix = level < 0.42 ? (0.42 - level) / (1 - level) : 0
        return Qt.rgba(tone.r + (1 - tone.r) * mix, tone.g + (1 - tone.g) * mix, tone.b + (1 - tone.b) * mix, 1)
    }

    function squareAt(x, y) {
        const column = Math.floor((x - squares.x) / squares.squareSize)
        const row = Math.floor((y - squares.y) / squares.squareSize)
        if (!(column >= 0 && column < 8 && row >= 0 && row < 8))
            return ""
        return "abcdefgh"[blackAtBottom ? 7 - column : column] + (blackAtBottom ? row + 1 : 8 - row)
    }

    function finishDrag() {
        const from = dragFrom
        const to = squareAt(dragPoint.x, dragPoint.y)
        dragFrom = ""
        if (from && to && to !== from && !selectable(to))
            pieceDropped(from, to)
    }

    // A new position or a blocked board cancels the drag.
    onFenChanged: dragFrom = ""
    onEnabledChanged: dragFrom = ""

    signal squareClicked(string coordinate)
    signal pieceDropped(string from, string to)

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
                readonly property color base: board.readable(light ? board.lightSquare : board.darkSquare)
                readonly property color labelColor: Qt.colorEqual(base, "#f3e2c6") ? "#926344"
                    : Qt.colorEqual(base, "#b88865") ? "#fff2de"
                    : board.luminance(base) > 0.5 ? "#2b2320" : "#ffffff"
                // Red is reserved for check and checkmate. Outlines keep the highlights visible on any square color.
                readonly property string outline: mated ? "#8a1737"
                    : board.rejectedSquare === coordinate ? "#5f5b57"
                    : board.selectedSquare === coordinate || board.dragFrom === coordinate ? "#94680f"
                    : board.hintSquare === coordinate ? "#1f5f99"
                    : recent ? "#8a8d2e" : ""
                border.width: outline ? Math.ceil(width * (mated ? 0.06 : 0.04)) : 0
                border.color: outline || "transparent"
                color: mated ? "#ef627c"
                     : board.rejectedSquare === coordinate ? "#aaa6a1"
                     : board.selectedSquare === coordinate || board.dragFrom === coordinate ? "#edc263"
                     : board.hintSquare === coordinate ? "#7db7e8"
                     : recent ? (light ? "#efeb94" : "#b9bd59")
                     : base

                TapHandler {
                    onTapped: board.squareClicked(square.coordinate)
                }

                DragHandler {
                    target: null
                    enabled: board.dragFrom === square.coordinate || board.selectable(square.coordinate)
                    onActiveChanged: {
                        if (active)
                            board.dragFrom = square.coordinate
                    }
                    onCentroidChanged: {
                        if (active)
                            board.dragPoint = board.mapFromItem(square, centroid.position)
                    }
                    onGrabChanged: (transition, point) => {
                        if (transition === PointerDevice.UngrabExclusive)
                            board.finishDrag()
                        else if (transition === PointerDevice.CancelGrabExclusive)
                            board.dragFrom = ""
                    }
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
                    source: board.pieceSource(square.piece)
                    opacity: board.dragFrom === square.coordinate ? 0.35 : 1
                }

                // The pale rim separates the marker from dark squares.
                Rectangle {
                    objectName: "target"
                    visible: board.targets.includes(square.coordinate)
                    anchors.centerIn: parent
                    width: square.width * (square.piece ? 0.95 : 0.28)
                    height: width
                    radius: width / 2
                    color: square.piece ? "transparent" : "#80342a23"
                    border.width: Math.ceil(width * 0.065)
                    border.color: square.piece ? "#95342a23" : "#60ffffff"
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
                    color: square.labelColor
                }

                Text {
                    visible: square.row === 7 && square.width >= 8
                    text: square.file
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: square.labelInset
                    font.pixelSize: square.labelSize
                    font.bold: true
                    color: square.labelColor
                }
            }
        }
    }

    Image {
        objectName: "draggedPiece"
        readonly property int size: Math.round(squares.squareSize * 0.9)
        visible: board.dragFrom !== ""
        x: board.dragPoint.x - width / 2
        y: board.dragPoint.y - height / 2
        width: size
        height: size
        sourceSize.width: size
        source: board.pieceSource(board.dragFrom ? board.pieceAt(board.dragFrom) : "")
    }
}
