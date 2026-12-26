import QtQuick
import QtTest
import "../contents/ui"
import "../contents/ui/Progress.js" as Progress
import "../contents/ui/Puzzles.js" as Puzzles

TestCase {
    name: "Progress"

    Component {
        id: controller
        PuzzleController {
            property date fakeNow: new Date(2026, 0, 30, 12)
            puzzleId: "first"
            opponentMove: "e8d7"
            startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
            solution: ["a2e6", "d7d8", "f7f8"]
            function now() { return fakeNow }
        }
    }

    readonly property var mate: ({ id: "second", startFen: "7k/8/5KQ1/8/8/8/8/8 w - - 0 1",
                                   lastMove: "", solution: ["g6g7"], rating: 700, themes: ["mateIn1"] })

    function test_countsEachSessionOnce() {
        const puzzle = createTemporaryObject(controller, this)
        compare(puzzle.progress.started, 0)
        puzzle.attempt("f7f8")
        verify(puzzle.retry)
        tryVerify(() => puzzle.canPlay)
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        puzzle.attempt("f7f8")
        verify(puzzle.solved)
        puzzle.recordSolve()
        puzzle.recordStart()
        compare(puzzle.progress.started, 1)
        compare(puzzle.progress.solved, 1)

        const restarted = createTemporaryObject(controller, this, { progressData: puzzle.progressData })
        compare(restarted.progress.started, 1)
        compare(restarted.progress.solved, 1)
        compare(restarted.streak, 1)
    }

    function solveOn(puzzle, date) {
        puzzle.fakeNow = date
        puzzle.startPuzzle(mate)
        puzzle.attempt("g6g7")
        verify(puzzle.solved)
        return puzzle.streak
    }

    function test_independentWidgetProgress() {
        const panel = createTemporaryObject(controller, this)
        const desktop = createTemporaryObject(controller, this)
        solveOn(panel, new Date(2026, 0, 29, 12))
        solveOn(panel, new Date(2026, 0, 30, 12))
        compare(desktop.progress.started, 0)
        compare(desktop.progress.history.length, 0)
        compare(desktop.streak, 0)

        const savedPanel = panel.progressData
        desktop.attempt("a2e6")
        compare(panel.progressData, savedPanel)

        const panelCopy = createTemporaryObject(controller, this, { progressData: savedPanel })
        const desktopCopy = createTemporaryObject(controller, this, { progressData: desktop.progressData })
        compare(panelCopy.progress.started, 2)
        compare(panelCopy.progress.solved, 2)
        compare(panelCopy.streak, 2)
        compare(panelCopy.progress.history[0].id, "second")
        compare(desktopCopy.progress.started, 1)
        compare(desktopCopy.progress.solved, 0)
        compare(desktopCopy.streak, 0)
        compare(desktopCopy.progress.history[0].id, "first")
    }

    function test_streak() {
        const puzzle = createTemporaryObject(controller, this)
        compare(puzzle.streak, 0)
        compare(solveOn(puzzle, new Date(2026, 0, 30, 23, 59)), 1)
        compare(solveOn(puzzle, new Date(2026, 0, 31, 0, 1)), 2)
        compare(solveOn(puzzle, new Date(2026, 0, 31, 20)), 2)
        compare(solveOn(puzzle, new Date(2026, 1, 1, 9)), 3)

        const reopened = createTemporaryObject(controller, this,
            { progressData: puzzle.progressData, fakeNow: new Date(2026, 1, 2, 9) })
        compare(reopened.streak, 3)
        reopened.fakeNow = new Date(2026, 1, 3, 9)
        reopened.clock.triggered()
        compare(reopened.streak, 0)
        compare(solveOn(reopened, new Date(2026, 1, 3, 10)), 1)
    }

    function test_historyRestoresPuzzle() {
        const puzzle = createTemporaryObject(controller, this)
        const start = puzzle.startFen
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        puzzle.attempt("f7f8")
        solveOn(puzzle, new Date(2026, 0, 31, 12))

        const restarted = createTemporaryObject(controller, this, { progressData: puzzle.progressData })
        compare(restarted.progress.history.map(entry => entry.id).join(" "), "second first")
        verify(restarted.progress.history[1].solved)
        compare(new Date(restarted.progress.history[1].played).getDate(), 30)
        restarted.startPuzzle(mate)
        verify(restarted.openHistory(1))
        compare(restarted.displayedFen, start)
        compare(restarted.opponentMove, "e8d7")
        compare(Array.from(restarted.solution).join(" "), "a2e6 d7d8 f7f8")
        verify(restarted.canPlay)
        restarted.attempt("a2e6")
        compare(restarted.progress.history.map(entry => entry.id).join(" "), "first second")
        compare(restarted.progress.started, 3)
    }

    function test_damagedData() {
        for (const text of ["", "{", "null", "[]", '{"started":-1,"solved":"x","history":[null,{"id":"bad"}]}']) {
            const puzzle = createTemporaryObject(controller, this, { progressData: text })
            compare(puzzle.progress.started, 0)
            const fen = puzzle.displayedFen
            verify(!puzzle.openHistory(0))
            compare(puzzle.displayedFen, fen)
            verify(puzzle.canPlay)
        }
    }

    function test_historyLimit() {
        const progress = Progress.parse("")
        for (let i = 0; i < 60; i++)
            Progress.recordStart(progress, { id: "p" + i }, new Date())
        compare(progress.history.length, 50)
        compare(progress.history[0].id, "p59")
        compare(progress.started, 60)
    }

    function test_offlineFilters() {
        const puzzle = createTemporaryObject(controller, this)
        puzzle.attempt("a2e6")
        tryCompare(puzzle, "solutionIndex", 2)
        const fen = puzzle.displayedFen
        puzzle.setFilters(0, 1199, "missingTheme")
        puzzle.loadOffline()
        verify(puzzle.loadError.includes("Clear the filters"))
        compare(puzzle.displayedFen, fen)
        compare(puzzle.solutionIndex, 2)
        verify(puzzle.canPlay)

        puzzle.setFilters(1200, 1599, "fork")
        compare(puzzle.loadError, "")
        for (let i = 0; i < 10; i++) {
            puzzle.loadOffline()
            verify(puzzle.rating >= 1200 && puzzle.rating <= 1599 && puzzle.themes.includes("fork"))
        }
        puzzle.setFilters(0, 0, "")
        verify(!puzzle.filtered)
        puzzle.loadOffline()
        compare(puzzle.loadError, "")
    }

    function test_hint() {
        const puzzle = createTemporaryObject(controller, this)
        const fen = puzzle.displayedFen
        puzzle.showHint()
        puzzle.showHint()
        compare(puzzle.hintSquare, "a2")
        compare(puzzle.displayedFen, fen)
        compare(puzzle.solutionIndex, 0)
        puzzle.attempt("a2e6")
        compare(puzzle.hintSquare, "")
        puzzle.showHint()
        compare(puzzle.hintSquare, "")
        tryCompare(puzzle, "solutionIndex", 2)
        tryVerify(() => puzzle.canPlay)
        puzzle.showHint()
        compare(puzzle.hintSquare, "f7")
        puzzle.startPuzzle(mate)
        compare(puzzle.hintSquare, "")
        puzzle.attempt("g6g7")
        puzzle.showHint()
        compare(puzzle.hintSquare, "")
    }
}
