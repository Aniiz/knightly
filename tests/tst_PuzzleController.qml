import QtQuick
import QtTest
import "../contents/ui"

TestCase {
    name: "PuzzleController"

    Component {
        id: controller
        PuzzleController {
            startFen: "7k/8/5KQ1/8/8/8/8/8 w - - 0 1"
            solution: ["g6g7"]
        }
    }

    Component {
        id: dailyController
        PuzzleController {
            startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
            solution: ["a2e6", "d7d8", "f7f8"]

            Component.onCompleted: client.createRequest = () => {
                const request = {
                    readyState: XMLHttpRequest.UNSENT,
                    status: 0,
                    responseText: "",
                    onreadystatechange: null,
                    method: "",
                    url: "",
                    sent: false,
                    aborted: false,
                    open(method, url) {
                        request.method = method
                        request.url = url
                    },
                    setRequestHeader() {},
                    send() { request.sent = true },
                    abort() { request.aborted = true },
                    finish(status, body) {
                        request.status = status
                        request.responseText = body
                        request.readyState = XMLHttpRequest.DONE
                        request.onreadystatechange()
                    }
                }
                return request
            }
        }
    }

    readonly property string dailyResponse: JSON.stringify({
        game: { pgn: "e4" },
        puzzle: { id: "daily-test", initialPly: 0, solution: ["e7e5"] }
    })
    readonly property string dailyFen: "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1"

    function test_retry() {
        const puzzle = createTemporaryObject(controller, this)
        compare(puzzle.displayedFen, puzzle.startFen)
        verify(!puzzle.retry)

        puzzle.attempt("g6e6")
        verify(!puzzle.retry)
        compare(puzzle.rejectedSquare, "")
        verify(puzzle.canPlay)
        compare(puzzle.displayedFen, puzzle.startFen)

        puzzle.attempt("g6g5")
        verify(puzzle.retry)
        compare(puzzle.rejectedSquare, "g5")
        compare(puzzle.displayedFen, "7k/8/5K2/6Q1/8/8/8/8 b - - 1 1")
        verify(!puzzle.canPlay)
        puzzle.attempt("g6g7")
        verify(!puzzle.solved)
        tryCompare(puzzle, "displayedFen", puzzle.startFen)
        verify(puzzle.canPlay)

        puzzle.attempt("g6g7")
        verify(puzzle.solved)
        verify(!puzzle.canPlay)
        verify(!puzzle.moveDelay.running)
        compare(puzzle.displayedFen, "7k/6Q1/5K2/8/8/8/8/8 b - - 1 1")
    }

    function test_randomPuzzle() {
        const puzzle = createTemporaryObject(dailyController, this)
        puzzle.loadPuzzle("next")
        const request = puzzle.client.pendingRequest
        compare(request.url, "https://lichess.org/api/puzzle/next")
        puzzle.loadPuzzle("daily")
        verify(puzzle.client.pendingRequest === request)
        compare(puzzle.requestedMode, "next")
        const position = puzzle.displayedFen
        request.finish(503, "")
        compare(puzzle.displayedFen, position)
        verify(puzzle.loadError.length > 0)

        puzzle.loadPuzzle("next")
        puzzle.client.pendingRequest.finish(200, JSON.stringify({
            game: { pgn: "e4 c6 d4 d5 exd5 cxd5 Nf3 Bg4 h3 Bxf3 gxf3 e6 Bf4 Nc6 c3 Nf6 Bg5 Be7 Bb5 a6 Bxc6+ bxc6 Rg1 O-O Nd2 Qb6 Nb3 a5 Qc2 Qb7 Nc5 Bxc5" },
            puzzle: { id: "Ekc7a", solution: ["g5f6", "g7g6", "d4c5"], initialPly: 31,
                      fen: "r4rk1/1q3ppp/2p1pn2/p1bp2B1/3P4/2P2P1P/PPQ2P2/R3K1R1 w Q - 0 1", lastMove: "e7c5" }
        }))
        compare(puzzle.loadError, "")
        compare(puzzle.opponentMove, "e7c5")
        puzzle.attempt("g5f6")
        tryCompare(puzzle, "solutionIndex", 2)
        puzzle.attempt("d4c5")
        verify(puzzle.solved)
    }

    function test_dailyReplacesSessionDuringOpponentDelay() {
        const puzzle = createTemporaryObject(dailyController, this)
        puzzle.loadPuzzle("daily")
        const request = puzzle.client.pendingRequest
        verify(puzzle.loading)
        verify(request.sent)
        compare(request.method, "GET")
        compare(request.url, "https://lichess.org/api/puzzle/daily")
        puzzle.loadPuzzle("daily")
        verify(puzzle.client.pendingRequest === request)

        puzzle.attempt("a2e6")
        compare(puzzle.solutionIndex, 1)
        verify(puzzle.moveDelay.running)
        request.finish(200, dailyResponse)
        verify(!puzzle.loading)
        verify(!puzzle.moveDelay.running)
        compare(puzzle.displayedFen, dailyFen)
        compare(puzzle.solutionIndex, 0)
        verify(puzzle.canPlay)

        puzzle.attempt("e7e5")
        verify(puzzle.solved)
    }

    function test_dailyFailureCanBeRetried_data() {
        return [
            { tag: "network", status: 0, body: "" },
            { tag: "http", status: 503, body: dailyResponse },
            { tag: "json", status: 200, body: "{" },
            { tag: "invalidPuzzle", status: 200, body: "{}" }
        ]
    }

    function test_dailyFailureCanBeRetried(data) {
        const puzzle = createTemporaryObject(dailyController, this)
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        compare(puzzle.opponentMove, "d7d8")
        const position = puzzle.displayedFen
        puzzle.loadPuzzle("daily")
        puzzle.client.pendingRequest.finish(data.status, data.body)
        verify(!puzzle.loading)
        verify(puzzle.loadError.length > 0)
        compare(puzzle.displayedFen, position)
        compare(puzzle.solutionIndex, 2)
        puzzle.attempt("f7f8")
        verify(puzzle.solved)
        verify(puzzle.checkmate)
        puzzle.loadPuzzle("daily")
        puzzle.client.pendingRequest.finish(200, dailyResponse)
        compare(puzzle.loadError, "")
        compare(puzzle.displayedFen, dailyFen)
        verify(!puzzle.solved)
        verify(!puzzle.checkmate)
    }

    function test_failureDiagnosis() {
        const puzzle = createTemporaryObject(dailyController, this)
        for (const status of [0, 429, 503, 200]) {
            puzzle.loadPuzzle("daily")
            puzzle.client.pendingRequest.finish(status, "{}")
            const hint = { 0: "connection", 429: "minute", 503: "503", 200: "Invalid" }
            verify(puzzle.loadError.includes(hint[status]))
            compare(puzzle.currentFen, puzzle.startFen)
        }
    }

    function test_requestTimeoutIgnoresLateResponse() {
        const puzzle = createTemporaryObject(dailyController, this)
        puzzle.client.requestTimeout.interval = 1
        puzzle.loadPuzzle("daily")
        const expired = puzzle.client.pendingRequest
        tryCompare(puzzle, "loading", false)
        verify(expired.aborted)
        verify(puzzle.loadError.length > 0)
        puzzle.client.requestTimeout.interval = 10000
        puzzle.loadPuzzle("daily")
        const retry = puzzle.client.pendingRequest
        expired.finish(200, dailyResponse)
        compare(puzzle.solutionIndex, 0)
        verify(puzzle.displayedFen !== dailyFen)
        verify(puzzle.client.pendingRequest === retry)
        retry.finish(200, dailyResponse)
        compare(puzzle.displayedFen, dailyFen)
    }
}
