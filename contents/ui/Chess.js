.pragma library
.import "vendor/chess.mjs" as Engine

// The session decides whether to keep the position after a legal move.
function tryMove(fen, uci) {
    const game = new Engine.Chess(fen)
    const rejected = { legal: false, fen: fen, checkmate: false }
    const move = findMove(game, uci)
    if (!move)
        return rejected

    game.move(move)
    return { legal: true, fen: game.fen(), checkmate: game.isCheckmate() }
}

function kingThreat(fen) {
    if (!fen)
        return null
    const game = new Engine.Chess(fen)
    if (!game.isCheck())
        return null
    return { king: game.turn() === "w" ? "K" : "k", mate: game.isCheckmate() }
}

function destinations(fen, square) {
    if (!square)
        return []
    return new Engine.Chess(fen).moves({ square: square, verbose: true }).map(move => move.to)
}

function findMove(game, uci, allowRookCastle = false) {
    if (typeof uci !== "string" || !/^[a-h][1-8][a-h][1-8][qrbn]?$/.test(uci))
        return undefined

    const moves = game.moves({ square: uci.slice(0, 2), verbose: true })
    return moves.find(move => move.lan === uci || (allowRookCastle && rookCastleUci(move) === uci))
}

// Lichess can express castling as a king move to the rook's square.
function rookCastleUci(move) {
    if (move.isKingsideCastle())
        return move.from + "h" + move.from[1]
    if (move.isQueensideCastle())
        return move.from + "a" + move.from[1]
    return undefined
}

function readPgn(pgn, expectedPlies) {
    const game = new Engine.Chess()
    game.loadPgn(pgn, { strict: true })
    const history = game.history({ verbose: true })
    if (history.length !== expectedPlies)
        throw new Error("Unexpected number of moves in the game PGN")

    const lastMove = history[history.length - 1]
    return { fen: game.fen(), lastMove: lastMove.lan, rookCastle: rookCastleUci(lastMove) }
}

function positionKey(fen) {
    return new Engine.Chess(fen).fen().split(" ").slice(0, 4).join(" ")
}

function normalizeSolution(fen, solution) {
    const game = new Engine.Chess(fen)
    return solution.map(uci => {
        const move = findMove(game, uci, true)
        if (!move)
            throw new Error("Illegal move in the puzzle solution")
        game.move(move)
        return move.lan
    })
}
