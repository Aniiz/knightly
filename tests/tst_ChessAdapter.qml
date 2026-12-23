import QtTest
import "../contents/ui/Chess.js" as Chess

TestCase {
    name: "ChessAdapter"
    readonly property string startFen: "7k/8/5KQ1/8/8/8/8/8 w - - 0 1"

    function test_destinations() {
        const targets = Chess.destinations(startFen, "g6")
        verify(targets.includes("g7"))
        verify(!targets.includes("e6"))
        compare(Chess.destinations(startFen, ""), [])
    }

    function test_rejected_data() {
        return [
            { tag: "queen cannot jump", uci: "g6e6" },
            { tag: "wrong side", uci: "h8h7" },
            { tag: "empty source", uci: "a1a2" },
            { tag: "invalid square", uci: "g6g9" },
            { tag: "unexpected promotion", uci: "g6g7q" },
            { tag: "SAN", uci: "Qg7#" }
        ]
    }

    function test_rejected(data) {
        const result = Chess.tryMove(startFen, data.uci)
        verify(!result.legal)
        compare(result.fen, startFen)
        verify(!result.checkmate)
    }

    function test_retry() {
        const attempt = Chess.tryMove(startFen, "g6g5")
        verify(attempt.legal)
        verify(!attempt.checkmate)
        compare(attempt.fen, "7k/8/5K2/6Q1/8/8/8/8 b - - 1 1")

        const mate = Chess.tryMove(startFen, "g6g7")
        verify(mate.legal)
        verify(mate.checkmate)
        compare(mate.fen, "7k/6Q1/5K2/8/8/8/8/8 b - - 1 1")
    }

    function test_castling() {
        const fen = "4k3/8/8/8/8/8/8/4K2R w K - 0 1"
        compare(Chess.tryMove(fen, "e1g1").fen, "4k3/8/8/8/8/8/8/5RK1 b - - 1 1")
    }

    function test_enPassant() {
        const fen = "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2"
        compare(Chess.tryMove(fen, "e5d6").fen, "4k3/8/3P4/8/8/8/8/4K3 b - - 0 2")
    }

    function test_promotion() {
        const fen = "7k/P7/8/8/8/8/8/K7 w - - 0 1"
        verify(!Chess.tryMove(fen, "a7a8").legal)
        compare(Chess.tryMove(fen, "a7a8n").fen, "N6k/8/8/8/8/8/8/K7 b - - 0 1")
    }
}
