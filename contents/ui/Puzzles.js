.pragma library
.import "Chess.js" as Chess

// Returns a clean copy of a stored puzzle, or throws when it cannot be played.
function validate(record) {
    if (typeof record?.id !== "string" || !record.id || typeof record.startFen !== "string" ||
        !Array.isArray(record.solution) || record.solution.length % 2 !== 1)
        throw new Error("Incomplete puzzle")
    return {
        id: record.id,
        startFen: record.startFen,
        lastMove: typeof record.lastMove === "string" ? record.lastMove : "",
        solution: Chess.normalizeSolution(record.startFen, record.solution),
        rating: Number.isFinite(record.rating) ? record.rating : 0,
        themes: Array.isArray(record.themes) ? record.themes.filter(theme => typeof theme === "string") : []
    }
}

// Both rating bounds are inclusive. Zero or an empty theme disables that filter.
function matches(record, filters) {
    const rating = record?.rating
    if ((filters.minRating || filters.maxRating) && !Number.isFinite(rating))
        return false
    return (!filters.minRating || rating >= filters.minRating)
        && (!filters.maxRating || rating <= filters.maxRating)
        && (!filters.theme || (Array.isArray(record?.themes) && record.themes.includes(filters.theme)))
}

// Picks a random playable match and repeats the current puzzle only when nothing else matches.
function pick(records, filters, currentId) {
    const candidates = records.filter(record => matches(record, filters))
    while (candidates.length) {
        const others = candidates.filter(record => record?.id !== currentId)
        const pool = others.length ? others : candidates
        const record = pool[Math.floor(Math.random() * pool.length)]
        try {
            return validate(record)
        } catch (error) {
            console.warn("Knightly skipped puzzle", record?.id, String(error))
            candidates.splice(candidates.indexOf(record), 1)
        }
    }
    return null
}

function themes(records) {
    const names = new Set()
    for (const record of records)
        for (const theme of record.themes)
            names.add(theme)
    return [...names].sort()
}

// "mateIn2" becomes "Mate in 2".
function themeLabel(theme) {
    const words = theme.replace(/([A-Z]|\d+)/g, " $1").trim().toLowerCase()
    return words.charAt(0).toUpperCase() + words.slice(1)
}
