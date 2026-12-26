import QtQuick
import QtTest
import "../contents/ui"
import "../contents/ui/OfflinePuzzles.js" as OfflinePuzzles

TestCase {
    id: suite
    name: "Interaction"
    when: windowShown
    visible: true
    width: 550
    height: 600

    Component {
        id: controller
        PuzzleController {
            puzzleId: "00sHx"
            opponentMove: "e8d7"
            startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
            solution: ["a2e6", "d7d8", "f7f8"]
        }
    }

    Component {
        id: screen
        PuzzleView {
            width: 400
            height: 500
        }
    }

    property var puzzle
    property var view

    function open(properties) {
        puzzle = createTemporaryObject(controller, suite, properties || {})
        view = createTemporaryObject(screen, suite, { puzzle })
        waitForRendering(view)
    }

    function cleanup() {
        if (view)
            view.destroy()
        view = null
        wait(1)
    }

    function center(name) {
        const square = findChild(view, name)
        return square.mapToItem(view, square.width / 2, square.height / 2)
    }

    function drag(from, target, hold) {
        const start = center(from)
        const end = typeof target === "string" ? center(target) : target
        mousePress(view, start.x, start.y)
        for (let i = 1; i <= 8; i++)
            mouseMove(view, start.x + (end.x - start.x) * i / 8, start.y + (end.y - start.y) * i / 8, 5, Qt.LeftButton)
        if (hold)
            hold()
        mouseRelease(view, end.x, end.y)
    }

    function test_dragMatchesClick() {
        open()
        drag("a2", "e6", () => {
            verify(findChild(view, "draggedPiece").visible)
            verify(findChild(view, "board").targets.includes("e6"))
        })
        const dragged = puzzle.displayedFen
        compare(puzzle.solutionIndex, 1)
        verify(!findChild(view, "draggedPiece").visible)
        cleanup()

        open()
        for (const name of ["a2", "e6"]) {
            const point = center(name)
            mouseClick(view, point.x, point.y)
        }
        compare(puzzle.displayedFen, dragged)
        compare(puzzle.solutionIndex, 1)
    }

    function test_invalidDrops() {
        open()
        const fen = puzzle.displayedFen
        drag("a2", Qt.point(2, 2))
        compare(puzzle.displayedFen, fen)
        verify(!puzzle.retry)
        drag("a2", "a3")
        verify(!puzzle.retry)
        drag("a2", "h5")
        verify(!puzzle.retry)
        compare(puzzle.rejectedSquare, "")
        compare(puzzle.progress.started, 0)
        compare(puzzle.displayedFen, fen)
        compare(puzzle.solutionIndex, 0)
        drag("d7", "d8")
        compare(puzzle.displayedFen, fen)
        verify(puzzle.canPlay)
    }

    // Red means check or checkmate, never a wrong answer.
    function test_wrongMoveIsNotRed_data() {
        return [
            { tag: "quiet", from: "g2", to: "g3" },
            { tag: "capture", from: "f7", to: "g7" },
            { tag: "check", from: "f7", to: "e7", check: true }
        ]
    }

    function test_wrongMoveIsNotRed(data) {
        open()
        const square = findChild(view, data.to)
        const king = findChild(view, "d7")
        const original = square.color.toString()
        drag(data.from, data.to)
        verify(puzzle.retry)
        compare(square.color.toString(), "#aaa6a1")
        compare(king.threatened, !!data.check)
        tryVerify(() => square.color.toString() === original, 2000)
        compare(puzzle.displayedFen, puzzle.startFen)
        verify(!king.threatened)
        verify(puzzle.canPlay)
        compare(findChild(view, "feedback").text, "Try again")

        // A check in the previous attempt must not affect the next one.
        drag("h2", "h3")
        compare(findChild(view, "h3").color.toString(), "#aaa6a1")
        verify(!king.threatened)
    }

    function test_positionChangeCancelsDrag() {
        open()
        const next = OfflinePuzzles.bundled[1]
        drag("a2", "e6", () => puzzle.startPuzzle(next))
        compare(puzzle.displayedFen, next.startFen)
        compare(puzzle.solutionIndex, 0)
        verify(!puzzle.retry)
    }

    function test_flippedPromotion() {
        open({ startFen: "7k/8/8/8/8/8/p7/7K b - - 0 1", solution: ["a2a1n"], opponentMove: "" })
        verify(findChild(view, "board").blackAtBottom)
        drag("a2", "a1")
        compare(puzzle.promotion, "a2a1")
        const button = findChild(view, "promote-n")
        tryVerify(() => button.visible && button.width > 0)
        mouseClick(button)
        verify(puzzle.solved)
    }

    function test_hintButton() {
        open()
        mouseClick(findChild(view, "hint"))
        compare(findChild(view, "a2").color.toString(), "#7db7e8")
        puzzle.attempt("a2e6")
        verify(!findChild(view, "hint").enabled)
    }

    function test_hintReplacesSelection() {
        open()
        for (const name of ["a2", "f7"]) {
            const point = center(name)
            mouseClick(view, point.x, point.y)
            compare(puzzle.selectedSquare, name)
            mouseClick(findChild(view, "hint"))
            compare(findChild(view, "a2").color.toString(), "#7db7e8")
            compare(puzzle.selectedSquare, "")
        }
    }

    function test_responsiveStats() {
        open({ progressData: JSON.stringify({ started: 1234, solved: 987 }) })
        const label = findChild(view, "stats")
        const button = findChild(view, "showStats")
        const popup = findChild(view, "statsDetails")
        view.width = 200
        tryVerify(() => button.visible && !label.visible)
        compare(button.text, "987 / 1234")
        verify(button.width <= button.parent.width)
        mouseClick(button)
        tryVerify(() => popup.visible)
        view.width = 540
        tryVerify(() => label.visible && !button.visible && !popup.visible)
        verify(label.width <= label.parent.width)
        compare(label.text, "Started 1234 · Solved 987 · Streak 0")
    }

    function test_filterControls() {
        open()
        mouseClick(findChild(view, "showFilters"))
        const ratings = findChild(view, "ratingFilter")
        const themes = findChild(view, "themeFilter")
        tryVerify(() => ratings.visible && themes.visible)
        ratings.activated(2)
        themes.activated(1)
        compare(puzzle.minRating, 1200)
        compare(puzzle.maxRating, 1599)
        compare(puzzle.theme, themes.names[1])
        mouseClick(findChild(view, "clearFilters"))
        verify(!puzzle.filtered)
        compare(ratings.currentIndex, 0)
        compare(themes.currentIndex, 0)
    }

    function test_historyList() {
        open()
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        mouseClick(findChild(view, "showHistory"))
        const list = findChild(view, "history")
        tryCompare(list, "count", 1)
        tryVerify(() => list.itemAtIndex(0) !== null)
        verify(list.itemAtIndex(0).text.includes("00sHx"))
        mouseClick(list.itemAtIndex(0))
        verify(!view.showHistory)
        compare(puzzle.solutionIndex, 0)
        compare(puzzle.displayedFen, puzzle.startFen)
    }

    function test_colors() {
        open()
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        const fen = puzzle.displayedFen
        const light = findChild(view, "a8")
        const dark = findChild(view, "a1")
        compare(light.color.toString(), "#f3e2c6")
        compare(dark.color.toString(), "#b88865")
        view.lightSquare = "#ddeeff"
        view.darkSquare = "#000000"
        compare(light.color.toString(), "#ddeeff")
        verify(findChild(view, "board").luminance(dark.color) > 0.4)
        compare(puzzle.displayedFen, fen)
        compare(puzzle.solutionIndex, 2)
    }
}
