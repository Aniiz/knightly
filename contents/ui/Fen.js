.pragma library

function readPlacement(fen) {
    const ranks = fen.trim().split(/\s+/, 1)[0].split("/");
    if (ranks.length !== 8)
        return [];

    const pieces = [];
    for (const rank of ranks) {
        const start = pieces.length;
        for (const symbol of rank) {
            if (/^[1-8]$/.test(symbol))
                pieces.push(...Array(Number(symbol)).fill(""));
            else if (/^[KQRBNPkqrbnp]$/.test(symbol))
                pieces.push(symbol);
            else
                return [];
        }
        if (pieces.length - start !== 8)
            return [];
    }
    return pieces;
}
