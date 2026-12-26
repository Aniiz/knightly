import QtQuick
import QtTest
import "../contents/ui/Chess.js" as Chess
import "../contents/ui/Puzzles.js" as Puzzles
import "../contents/ui/OfflinePuzzles.js" as OfflinePuzzles

TestCase {
    name: "Puzzles"

    readonly property var fixtures: [
        { id: "low", rating: 1199, themes: ["fork"] },
        { id: "edge", rating: 1200, themes: ["fork", "pin"] },
        { id: "top", rating: 1599, themes: ["pin"] },
        { id: "bare" }
    ]

    function ids(filters) {
        return fixtures.filter(record => Puzzles.matches(record, filters)).map(record => record.id).join(" ")
    }

    function test_bundledSolutionsReplay() {
        const seen = new Set()
        for (const record of OfflinePuzzles.bundled) {
            verify(!seen.has(record.id), record.id)
            seen.add(record.id)
            const puzzle = Puzzles.validate(record)
            verify(puzzle.rating > 0 && puzzle.themes.length > 0, record.id)
            let fen = puzzle.startFen
            for (const move of puzzle.solution) {
                const result = Chess.tryMove(fen, move)
                verify(result.legal, record.id + " " + move)
                fen = result.fen
            }
        }
        verify(seen.size > 50)
        verify(seen.has("00sHx"))
    }

    function test_filters() {
        compare(ids({}), "low edge top bare")
        compare(ids({ maxRating: 1199 }), "low")
        compare(ids({ minRating: 1200, maxRating: 1599 }), "edge top")
        compare(ids({ theme: "fork" }), "low edge")
        compare(ids({ minRating: 1200, theme: "fork" }), "edge")
        compare(ids({ minRating: 2000 }), "")
    }

    function test_pickSkipsMalformed() {
        const good = OfflinePuzzles.bundled[0]
        const records = [
            null, { id: "empty" },
            { id: "fen", startFen: "nonsense", solution: ["a2a4"] },
            { id: "illegal", startFen: good.startFen, solution: ["a1a8"] },
            good
        ]
        for (let i = 0; i < 20; i++)
            compare(Puzzles.pick(records, {}, "other").id, good.id)
        compare(Puzzles.pick(records, {}, good.id).id, good.id)
        compare(Puzzles.pick(records.slice(0, 4), {}, ""), null)
    }

    function test_themeLabel() {
        compare(Puzzles.themeLabel("mateIn2"), "Mate in 2")
        compare(Puzzles.themeLabel("fork"), "Fork")
    }
}
