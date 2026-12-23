import QtTest
import "../contents/ui/vendor/chess.mjs" as Engine

TestCase {
    name: "Chess"
    readonly property string startFen: "7k/8/5KQ1/8/8/8/8/8 w - - 0 1"

    function test_mate() {
        const game = new Engine.Chess(startFen)
        verify(!game.isCheckmate())
        const move = game.move("g6g7")
        compare(move.san, "Qg7#")
        verify(game.isCheckmate())
        compare(game.fen(), "7k/6Q1/5K2/8/8/8/8/8 b - - 1 1")
    }

    function test_retry() {
        const game = new Engine.Chess(startFen)
        compare(game.move("g6g5").san, "Qg5")
        verify(!game.isCheckmate())
        game.undo()
        compare(game.fen(), startFen)
        game.move("g6g7")
        verify(game.isCheckmate())
    }
}
