import QtQuick
import "Lichess.js" as Lichess

QtObject {
    id: client
    property var pendingRequest: null
    signal loaded(var record)
    signal failed(string message)

    Component.onDestruction: cancel()

    readonly property Timer requestTimeout: Timer {
        interval: 10000
        onTriggered: {
            client.failed(qsTr("Lichess timed out."))
            client.cancel()
        }
    }

    property var createRequest: () => new XMLHttpRequest()

    function cancel() {
        requestTimeout.stop()
        const request = pendingRequest
        pendingRequest = null
        if (request)
            request.abort()
    }

    function load(mode: string) {
        const failureMessage = mode === "daily" ? qsTr("Could not load the daily puzzle.")
            : qsTr("Could not load a random puzzle.")
        const request = createRequest()
        pendingRequest = request
        request.onreadystatechange = function() {
            if (client.pendingRequest !== request || request.readyState !== XMLHttpRequest.DONE)
                return

            client.requestTimeout.stop()
            try {
                if (request.status !== 200)
                    throw new Error("Unexpected HTTP status")

                const nextPuzzle = Lichess.normalizePuzzle(JSON.parse(request.responseText))
                client.loaded(nextPuzzle)
            } catch (error) {
                console.warn("Knightly", mode, request.status, String(error))
                client.failed(request.status === 0 ? qsTr("No connection to Lichess.")
                    : request.status === 429 ? qsTr("Lichess rate limit. Wait a minute.")
                    : request.status === 200 ? qsTr("Invalid or unsupported puzzle.")
                    : qsTr("Lichess error (HTTP %1).").arg(request.status))
            }
            client.pendingRequest = null
        }
        try {
            request.open("GET", "https://lichess.org/api/puzzle/" + mode)
            request.setRequestHeader("Accept", "application/json")
            requestTimeout.start()
            request.send()
        } catch (error) {
            failed(failureMessage)
            cancel()
        }
    }
}
