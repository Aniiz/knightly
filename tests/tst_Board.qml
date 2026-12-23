import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    name: "Board"

    Component {
        id: session
        PuzzleController {
            startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
            solution: ["a2e6", "d7d8", "f7f8"]
        }
    }

    Component {
        id: view
        Board {
            required property var puzzle
            width: 400
            height: 400
            fen: puzzle.displayedFen
            opponentMove: puzzle.opponentMove
        }
    }

    function test_recreateBoard() {
        const puzzle = createTemporaryObject(session, this)
        const board = createTemporaryObject(view, this, { puzzle })
        verify(board.selectable("a2"))
        verify(!board.selectable("d7"))
        board.selectedSquare = "a2"
        verify(board.targets.includes("e6"))
        board.selectedSquare = ""
        puzzle.attempt("a2e6")
        tryCompare(board, "opponentMove", "d7d8")
        const fen = board.fen
        board.destroy()
        wait(1)
        const reopened = createTemporaryObject(view, this, { puzzle })
        compare(reopened.fen, fen)
        compare(reopened.opponentMove, "d7d8")
        puzzle.attempt("f7f8")
        verify(puzzle.checkmate)
    }
}
