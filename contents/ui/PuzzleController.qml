import QtQuick
import "Chess.js" as Chess
import "Progress.js" as Progress
import "Puzzles.js" as Puzzles
import "OfflinePuzzles.js" as OfflinePuzzles

QtObject {
    id: puzzle

    required property string startFen
    required property list<string> solution

    property string puzzleId
    property int rating: 0
    property var themes: []

    property string currentFen: startFen
    property string displayedFen: startFen
    property int solutionIndex: 0
    property string promotion
    property string selectedSquare
    property string opponentMove
    property string rejectedSquare
    property string hintSquare
    property bool retry: false
    property bool solved: false
    property bool checkmate: false
    readonly property bool canPlay: !solved && !moveDelay.running && !promotion
    readonly property bool loading: client.pendingRequest !== null
    property string requestedMode
    property string loadError
    readonly property LichessClient client: LichessClient {
        onLoaded: record => puzzle.startPuzzle(record)
        onFailed: message => puzzle.loadError = message
    }

    property var offlinePuzzles: OfflinePuzzles.bundled
    property int minRating: 0
    property int maxRating: 0
    property string theme
    readonly property bool filtered: minRating > 0 || maxRating > 0 || theme !== ""

    // The widget stores this JSON in its settings.
    property string progressData
    readonly property var progress: Progress.parse(progressData)
    property date today: now()
    readonly property int streak: Progress.currentStreak(progress, today)
    property bool sessionStarted: false
    property bool sessionSolved: false

    signal puzzleChanged()

    readonly property Timer clock: Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: puzzle.today = puzzle.now()
    }

    readonly property Timer moveDelay: Timer {
        interval: 700
        onTriggered: {
            if (!puzzle.retry) {
                const reply = Chess.tryMove(puzzle.currentFen, puzzle.solution[puzzle.solutionIndex])
                puzzle.opponentMove = puzzle.solution[puzzle.solutionIndex]
                puzzle.currentFen = reply.fen
                puzzle.solutionIndex++
            }
            puzzle.displayedFen = puzzle.currentFen
        }
    }

    // Marking the wrong square is brief feedback.
    readonly property Timer rejectionDelay: Timer {
        interval: puzzle.moveDelay.interval
        onTriggered: puzzle.rejectedSquare = ""
    }

    function now() {
        return new Date()
    }

    function startPuzzle(record: var) {
        moveDelay.stop()
        puzzleId = record.id
        rating = record.rating || 0
        themes = record.themes || []
        startFen = record.startFen
        solution = record.solution
        currentFen = record.startFen
        displayedFen = record.startFen
        solutionIndex = 0
        opponentMove = record.lastMove
        rejectedSquare = ""
        hintSquare = ""
        retry = false
        solved = false
        checkmate = false
        selectedSquare = ""
        promotion = ""
        sessionStarted = false
        sessionSolved = false
        puzzleChanged()
    }

    function loadOffline() {
        if (loading)
            return
        requestedMode = "offline"
        const record = Puzzles.pick(offlinePuzzles, { minRating, maxRating, theme }, puzzleId)
        loadError = record ? "" : qsTr("No offline puzzle matches. Clear the filters to see them all.")
        if (record)
            startPuzzle(record)
    }

    function setFilters(minimum: int, maximum: int, name: string) {
        minRating = minimum
        maxRating = maximum
        theme = name
        if (requestedMode === "offline")
            loadError = ""
    }

    function openHistory(index: int): bool {
        try {
            const record = Puzzles.validate(progress.history[index])
            client.cancel()
            requestedMode = ""
            loadError = ""
            startPuzzle(record)
            return true
        } catch (error) {
            console.warn("Knightly history", String(error))
            requestedMode = ""
            loadError = qsTr("This saved puzzle cannot be opened.")
            return false
        }
    }

    function showHint() {
        if (!canPlay || solutionIndex >= solution.length)
            return
        // The selection color would cover the hint on the same square.
        selectedSquare = ""
        hintSquare = solution[solutionIndex].slice(0, 2)
    }

    // The first legal move starts a session. Opening a puzzle alone does not.
    function recordStart() {
        if (sessionStarted)
            return
        sessionStarted = true
        const next = Progress.parse(progressData)
        Progress.recordStart(next, {
            id: puzzleId, startFen: startFen, lastMove: opponentMove, solution: Array.from(solution),
            rating: rating, themes: themes
        }, now())
        progressData = JSON.stringify(next)
    }

    function recordSolve() {
        if (sessionSolved)
            return
        sessionSolved = true
        today = now()
        const next = Progress.parse(progressData)
        Progress.recordSolve(next, puzzleId, today)
        progressData = JSON.stringify(next)
    }

    function loadPuzzle(mode: string) {
        if (loading || (mode !== "daily" && mode !== "next"))
            return

        requestedMode = mode
        loadError = ""
        client.load(mode)
    }

    function play(move: string) {
        if (!canPlay)
            return
        if (/[18]$/.test(move) && Chess.tryMove(currentFen, move + "q").legal)
            promotion = move
        else
            attempt(move)
    }

    function choosePromotion(piece: string) {
        if (!promotion || !/^[qrbn]$/.test(piece))
            return
        const move = promotion + piece
        promotion = ""
        attempt(move)
    }

    function attempt(uci: string) {
        if (!canPlay)
            return

        const result = Chess.tryMove(currentFen, uci)
        // An illegal move is not an answer, so the piece just goes back.
        if (!result.legal)
            return

        recordStart()
        const lastMove = solutionIndex === solution.length - 1
        retry = uci !== solution[solutionIndex] && !(lastMove && result.checkmate)
        rejectedSquare = retry ? uci.slice(2, 4) : ""
        if (retry) {
            rejectionDelay.restart()
            moveDelay.start()
            displayedFen = result.fen
            return
        }

        hintSquare = ""
        currentFen = result.fen
        solutionIndex++
        solved = lastMove
        if (solved)
            recordSolve()
        checkmate = result.checkmate
        if (!solved)
            moveDelay.start()
        displayedFen = currentFen
    }
}
