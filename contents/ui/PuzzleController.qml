import QtQuick
import "Chess.js" as Chess
import "Lichess.js" as Lichess

QtObject {
    id: puzzle

    required property string startFen
    required property list<string> solution

    property string currentFen: startFen
    property string displayedFen: startFen
    property int solutionIndex: 0
    property string promotion
    property string selectedSquare
    property string opponentMove
    property string rejectedSquare
    property bool retry: false
    property bool solved: false
    property bool checkmate: false
    readonly property bool canPlay: !solved && !moveDelay.running && !promotion
    readonly property bool loading: pendingRequest !== null
    property string requestedMode
    property string loadError
    property var pendingRequest: null

    signal puzzleChanged()

    readonly property Timer requestTimeout: Timer {
        interval: 10000
        onTriggered: {
            puzzle.loadError = qsTr("Lichess timed out.")
            puzzle.cancelRequest()
        }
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

    Component.onDestruction: cancelRequest()

    function createRequest() {
        return new XMLHttpRequest()
    }

    function cancelRequest() {
        const request = pendingRequest
        pendingRequest = null
        if (request)
            request.abort()
    }

    function loadPuzzle(mode: string) {
        if (loading || (mode !== "daily" && mode !== "next"))
            return

        requestedMode = mode
        const failureMessage = mode === "daily" ? qsTr("Could not load the daily puzzle.")
            : qsTr("Could not load a random puzzle.")
        loadError = ""
        const request = createRequest()
        pendingRequest = request
        request.onreadystatechange = function() {
            if (puzzle.pendingRequest !== request || request.readyState !== XMLHttpRequest.DONE)
                return

            puzzle.requestTimeout.stop()
            try {
                if (request.status !== 200)
                    throw new Error("Unexpected HTTP status")

                const nextPuzzle = Lichess.normalizePuzzle(JSON.parse(request.responseText))
                puzzle.moveDelay.stop()
                puzzle.startFen = nextPuzzle.startFen
                puzzle.solution = nextPuzzle.solution
                puzzle.currentFen = nextPuzzle.startFen
                puzzle.displayedFen = nextPuzzle.startFen
                puzzle.solutionIndex = 0
                puzzle.opponentMove = nextPuzzle.lastMove
                puzzle.rejectedSquare = ""
                puzzle.retry = false
                puzzle.solved = false
                puzzle.checkmate = false
                puzzle.selectedSquare = ""
                puzzle.promotion = ""
                puzzle.puzzleChanged()
            } catch (error) {
                console.warn("Knightly", mode, request.status, String(error))
                puzzle.loadError = request.status === 0 ? qsTr("No connection to Lichess.")
                    : request.status === 429 ? qsTr("Lichess rate limit. Wait a minute.")
                    : request.status === 200 ? qsTr("Invalid or unsupported puzzle.")
                    : qsTr("Lichess error (HTTP %1).").arg(request.status)
            }
            puzzle.pendingRequest = null
        }
        try {
            request.open("GET", "https://lichess.org/api/puzzle/" + mode)
            request.setRequestHeader("Accept", "application/json")
            requestTimeout.start()
            request.send()
        } catch (error) {
            requestTimeout.stop()
            loadError = failureMessage
            cancelRequest()
        }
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
        const lastMove = solutionIndex === solution.length - 1
        retry = !result.legal || (uci !== solution[solutionIndex] && !(lastMove && result.checkmate))
        rejectedSquare = retry ? uci.slice(2, 4) : ""
        if (retry) {
            if (result.legal) {
                moveDelay.start()
                displayedFen = result.fen
            }
            return
        }

        currentFen = result.fen
        solutionIndex++
        solved = lastMove
        checkmate = result.checkmate
        if (!solved)
            moveDelay.start()
        displayedFen = currentFen
    }
}
