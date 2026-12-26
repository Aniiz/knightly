.pragma library

const HISTORY_LIMIT = 50

function count(value) {
    return Number.isSafeInteger(value) && value > 0 ? value : 0
}

function parse(text) {
    let data = null
    try {
        data = JSON.parse(text)
    } catch (error) {
        // An empty or damaged setting starts from zero.
    }
    return {
        started: count(data?.started),
        solved: count(data?.solved),
        streak: count(data?.streak),
        lastSolved: /^\d{4}-\d{2}-\d{2}$/.test(data?.lastSolved) ? data.lastSolved : "",
        history: Array.isArray(data?.history) ? data.history.filter(entry => typeof entry?.id === "string") : []
    }
}

function dayKey(date) {
    const pad = value => String(value).padStart(2, "0")
    return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

// Compares calendar days, so daylight saving changes do not matter.
function daysSince(key, date) {
    const [year, month, day] = key.split("-").map(Number)
    return Math.round((Date.UTC(date.getFullYear(), date.getMonth(), date.getDate())
                       - Date.UTC(year, month - 1, day)) / 86400000)
}

// Traveling west can put the last solve on tomorrow's date, which keeps the streak.
function currentStreak(progress, date) {
    if (!progress.lastSolved)
        return 0
    const days = daysSince(progress.lastSolved, date)
    return days >= -1 && days <= 1 ? progress.streak : 0
}

function recordStart(progress, puzzle, date) {
    progress.started++
    if (!puzzle.id)
        return
    const entry = Object.assign({}, puzzle, { played: date.toISOString(), solved: false })
    progress.history = [entry, ...progress.history.filter(other => other.id !== puzzle.id)].slice(0, HISTORY_LIMIT)
}

function recordSolve(progress, id, date) {
    progress.solved++
    const entry = progress.history.find(other => other.id === id)
    if (entry)
        entry.solved = true

    const days = progress.lastSolved ? daysSince(progress.lastSolved, date) : NaN
    if (days === 0 || days === -1)
        return
    progress.streak = days === 1 ? progress.streak + 1 : 1
    progress.lastSolved = dayKey(date)
}
