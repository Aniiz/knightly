import QtQuick
import QtTest
import "../contents/ui"
import "../contents/ui/Chess.js" as Chess
import "../contents/ui/Lichess.js" as Lichess

TestCase {
    name: "LichessPuzzle"

    // Puzzle 00sHx, sample from https://database.lichess.org/#puzzles
    readonly property string beforeFen: "q3k1nr/1pp1nQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 b k - 0 17"
    readonly property var moves: ["e8d7", "a2e6", "d7d8", "f7f8"]
    readonly property string startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
    readonly property string mateFen: "q2k1Qnr/1pp1n1pp/3pB3/1P2p3/4P3/B1PP1b2/6PP/5K2 b - - 4 19"

    Component {
        id: controller
        PuzzleController {}
    }

    function test_normalizeOnlinePuzzle_data() {
        // Captured from /api/puzzle/daily and /api/puzzle/next on 2026-12-15.
        return [
            {
                tag: "daily_ibEyB",
                id: "ibEyB",
                pgn: "c4 e5 g3 Nf6 Bg2 c6 Nf3 Qc7 O-O d5 b3 Bd6 Bb2 e4 Nd4 h5 cxd5 cxd5 d3 a6 dxe4 h4 Nd2 hxg3 fxg3 Bxg3 hxg3 Qxg3 Rf2",
                initialPly: 28,
                position: "rnb1k2r/1p3pp1/p4n2/3p4/3NP3/1P4q1/PB1NPRB1/R2Q2K1 b kq -",
                clocks: "1 15",
                lastMove: "f1f2",
                solution: ["f6g4", "f2f3", "h8h1", "g1h1", "g3h2"]
            },
            {
                tag: "next_G23nI",
                id: "G23nI",
                pgn: "e4 c5 Nf3 e6 Nc3 d5 exd5 exd5 d4 cxd4 Qxd4 Nf6 Bg5 Be7 Bxf6 Bxf6 Bb5+ Nc6 Bxc6+ bxc6 Qe3+ Be6 Nd4 O-O Nxe6 fxe6 Qxe6+ Kh8 O-O Bxc3 bxc3 Qb6 Rab1 Qc5 Rb3 Rae8 Qg4",
                initialPly: 36,
                position: "4rr1k/p5pp/2p5/2qp4/6Q1/1RP5/P1P2PPP/5RK1 b - -",
                clocks: "6 19",
                lastMove: "e6g4",
                solution: ["c5f2", "f1f2", "e8e1", "f2f1", "e1f1"]
            }
        ]
    }

    function test_normalizeOnlinePuzzle(data) {
        const response = {
            game: { pgn: data.pgn },
            puzzle: {
                id: data.id,
                initialPly: data.initialPly,
                fen: data.position + " 1 1",
                lastMove: data.lastMove,
                solution: data.solution
            }
        }
        const normalized = Lichess.normalizePuzzle(response)
        compare(normalized.id, data.id)
        compare(normalized.startFen, data.position + " " + data.clocks)
        compare(normalized.lastMove, data.lastMove)
        compare(normalized.solution, data.solution)

        const puzzle = createTemporaryObject(controller, this, {
            startFen: normalized.startFen, solution: normalized.solution
        })
        verify(puzzle)
        puzzle.attempt(data.solution[0])
        compare(puzzle.solutionIndex, 1)
        verify(!puzzle.retry)

        delete response.puzzle.fen
        delete response.puzzle.lastMove
        compare(Lichess.normalizePuzzle(response), normalized)
    }

    function test_normalizeCastling() {
        const response = {
            game: { pgn: "e4 e5 Nf3 Nc6 Bc4 Nf6" },
            puzzle: { id: "castle", initialPly: 5, solution: ["e1h1"] }
        }
        compare(Lichess.normalizePuzzle(response).solution, ["e1g1"])

        response.game.pgn += " O-O"
        response.puzzle.initialPly = 6
        response.puzzle.lastMove = "e1h1"
        response.puzzle.solution = ["f6e4"]
        compare(Lichess.normalizePuzzle(response).lastMove, "e1g1")
    }

    function test_rejectInconsistentPuzzle_data() {
        return [
            { tag: "wrong ply", field: "initialPly", value: 1 },
            { tag: "wrong last move", field: "lastMove", value: "e2e3" },
            { tag: "wrong turn", field: "fen", value: "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 1" },
            { tag: "illegal solution", field: "solution", value: ["a7a4"] },
            { tag: "empty solution", field: "solution", value: [] }
        ]
    }

    function test_rejectInconsistentPuzzle(data) {
        const response = {
            game: { pgn: "e4" },
            puzzle: { id: "test", initialPly: 0, solution: ["e7e5"] }
        }
        response.puzzle[data.field] = data.value
        let rejected = false
        try {
            Lichess.normalizePuzzle(response)
        } catch (error) {
            rejected = true
        }
        verify(rejected)
    }

    function test_replayExportedPuzzle() {
        const lastMove = moves[0]
        const solution = moves.slice(1)

        const setup = Chess.tryMove(beforeFen, lastMove)
        verify(setup.legal)
        compare(setup.fen, startFen)
        verify(!setup.checkmate)

        let fen = setup.fen
        for (let index = 0; index < solution.length; index++) {
            const move = Chess.tryMove(fen, solution[index])
            verify(move.legal, solution[index])
            compare(move.checkmate, index === solution.length - 1)
            fen = move.fen
        }
        compare(fen, mateFen)
    }

    function test_automaticReplyAndRetry() {
        const puzzle = createTemporaryObject(controller, this, {
            startFen: startFen, solution: moves.slice(1)
        })
        verify(puzzle)
        puzzle.attempt("a2e6")
        compare(puzzle.displayedFen, "q5nr/1ppknQpp/3pB3/1P2p3/4P3/B1PP1b2/6PP/5K2 b - - 2 18")
        verify(!puzzle.canPlay)
        verify(!puzzle.retry)
        puzzle.attempt("d7d8")
        compare(puzzle.solutionIndex, 1)
        const afterReply = "q2k2nr/1pp1nQpp/3pB3/1P2p3/4P3/B1PP1b2/6PP/5K2 w - - 3 19"
        tryCompare(puzzle, "displayedFen", afterReply)
        verify(puzzle.canPlay)
        verify(!puzzle.solved)

        puzzle.attempt("f7g8")
        verify(puzzle.retry)
        verify(!puzzle.canPlay)
        verify(puzzle.displayedFen !== afterReply)
        tryCompare(puzzle, "displayedFen", afterReply)
        verify(puzzle.canPlay)
        compare(puzzle.solutionIndex, 2)

        puzzle.attempt("f7f8")
        verify(puzzle.solved)
        verify(puzzle.checkmate)
        verify(!puzzle.retry)
        verify(!puzzle.canPlay)
        compare(puzzle.displayedFen, mateFen)
    }
}
