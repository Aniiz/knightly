pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Controls.impl as ControlsImpl
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "OfflinePuzzles.js" as OfflinePuzzles

PlasmoidItem {
    id: root

    // Plasma creates these keys dynamically from contents/config/main.xml.
    readonly property var settings: Plasmoid.configuration

    PuzzleController {
        id: session

        readonly property var first: OfflinePuzzles.bundled[0]

        puzzleId: first.id
        rating: first.rating
        themes: first.themes
        opponentMove: first.lastMove
        startFen: first.startFen
        solution: first.solution
        progressData: root.settings.progress
        onProgressDataChanged: root.settings.progress = progressData
    }

    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar
        ? fullRepresentation : compactRepresentation

    compactRepresentation: Controls.ToolButton {
        contentItem: ControlsImpl.IconImage {
            source: Qt.resolvedUrl("../images/knight-symbolic.svg")
            fillMode: Image.PreserveAspectFit
            color: Kirigami.Theme.textColor
        }
        Accessible.name: "Knightly"
        padding: 0
        onClicked: root.expanded = !root.expanded
    }

    fullRepresentation: PuzzleView {
        puzzle: session
        lightSquare: root.settings.lightSquare
        darkSquare: root.settings.darkSquare
    }
}
