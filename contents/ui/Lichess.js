.pragma library
.import "Chess.js" as Chess

function normalizePuzzle(response) {
    const game = response?.game
    const puzzle = response?.puzzle
    if (typeof game?.pgn !== "string" || !game.pgn.trim() ||
        typeof puzzle?.id !== "string" || !puzzle.id.trim() ||
        !Number.isSafeInteger(puzzle.initialPly) || puzzle.initialPly < 0 ||
        !Array.isArray(puzzle.solution) || puzzle.solution.length % 2 !== 1)
        throw new Error("Incomplete Lichess puzzle")

    // initialPly counts the half-moves before the move that sets up the puzzle.
    const position = Chess.readPgn(game.pgn, puzzle.initialPly + 1)
    if (puzzle.fen !== undefined &&
        (typeof puzzle.fen !== "string" || Chess.positionKey(puzzle.fen) !== Chess.positionKey(position.fen)))
        throw new Error("Lichess FEN disagrees with the game PGN")
    if (puzzle.lastMove !== undefined &&
        puzzle.lastMove !== position.lastMove && puzzle.lastMove !== position.rookCastle)
        throw new Error("Lichess last move disagrees with the game PGN")

    return {
        id: puzzle.id,
        startFen: position.fen,
        lastMove: position.lastMove,
        solution: Chess.normalizeSolution(position.fen, puzzle.solution),
        rating: puzzle.rating,
        themes: puzzle.themes
    }
}
