import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    name: "PuzzleView"
    when: windowShown
    visible: true
    width: 550
    height: 550

    Component {
        id: controller
        PuzzleController {}
    }

    Component {
        id: screen
        PuzzleView {
            width: 300
            height: 400
        }
    }

    function test_promotion_data() {
        return [
            { tag: "queen", piece: "q" },
            { tag: "rook", piece: "r" },
            { tag: "bishop", piece: "b" },
            { tag: "knight", piece: "n" },
            { tag: "black", piece: "n", black: true }
        ]
    }

    function test_promotion(data) {
        const move = data.black ? "a2a1" : "a7a8"
        const puzzle = createTemporaryObject(controller, this, {
            startFen: data.black ? "7k/8/8/8/8/8/p7/7K b - - 0 1" : "7k/P7/8/8/8/8/8/7K w - - 0 1",
            solution: [move + data.piece]
        })
        let view = createTemporaryObject(screen, this, { puzzle })
        const board = findChild(view, "board")
        board.squareClicked(move.slice(0, 2))
        board.squareClicked(move.slice(2))
        compare(puzzle.promotion, move)
        verify(!puzzle.canPlay)
        view.destroy()
        wait(1)
        view = createTemporaryObject(screen, this, { puzzle })
        const button = findChild(view, "promote-" + data.piece)
        tryVerify(() => button.visible && button.width > 0)
        mouseClick(button)
        verify(puzzle.solved)
        compare(puzzle.promotion, "")
        view.destroy()
        wait(1)
    }

    function test_threat_data() {
        return [
            { tag: "black", fen: "7k/8/5K2/8/8/8/8/7R b - - 0 1", king: "h8", label: "Black in check!" },
            { tag: "white", fen: "7r/8/8/8/8/5k2/8/7K w - - 0 1", king: "h1", label: "White in check!" },
            { tag: "mate black", fen: "7k/6Q1/5K2/8/8/8/8/8 b - - 0 1", king: "h8", label: "Checkmate!", mate: true },
            { tag: "mate white", fen: "8/8/8/8/8/5k2/6q1/7K w - - 0 1", king: "h1", label: "Checkmate!", mate: true }
        ]
    }

    function test_threat(data) {
        const puzzle = createTemporaryObject(controller, this, { startFen: data.fen, solution: [] })
        const view = createTemporaryObject(screen, this, { puzzle })
        const king = findChild(view, data.king)
        verify(king.threatened)
        const glow = findChild(king, "checkGlow")
        if (data.mate) {
            compare(king.color.toString(), "#ef627c")
            compare(glow.status, Image.Null)
        } else {
            compare(king.border.width, 0)
            tryCompare(glow, "status", Image.Ready)
        }
        compare(findChild(view, "feedback").text, data.label)
        view.destroy()
        wait(1)
    }

    function test_resume() {
        const puzzle = createTemporaryObject(controller, this, {
            startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18",
            solution: ["a2e6", "d7d8", "f7f8"]
        })
        let view = createTemporaryObject(screen, this, { puzzle })
        puzzle.play("a2e6")
        compare(findChild(view, "feedback").text, "Check!")
        view.destroy()
        tryCompare(puzzle, "solutionIndex", 2)
        view = createTemporaryObject(screen, this, { puzzle })
        const board = findChild(view, "board")
        compare(board.fen, puzzle.currentFen)
        compare(board.threat, null)
        view.width = 500
        tryVerify(() => board.width > 400)
        board.squareClicked("f7")
        board.squareClicked("f8")
        verify(puzzle.checkmate)
        compare(findChild(view, "feedback").text, "Checkmate!")
        view.destroy()
        wait(1)
    }
}
