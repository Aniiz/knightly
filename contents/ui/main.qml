pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Controls.impl as ControlsImpl
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    PuzzleController {
        id: session

        // Lichess puzzle 00sHx after e8d7.
        opponentMove: "e8d7"
        startFen: "q5nr/1ppknQpp/3p4/1P2p3/4P3/B1PP1b2/B5PP/5K2 w - - 1 18"
        solution: ["a2e6", "d7d8", "f7f8"]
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
    }
}
