import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Item {
    id: stats
    required property PuzzleController puzzle
    readonly property int started: puzzle.progress.started
    readonly property int solved: puzzle.progress.solved
    readonly property int streak: puzzle.streak
    readonly property bool compact: summary.implicitWidth > width

    implicitWidth: summary.implicitWidth
    implicitHeight: Math.max(summary.implicitHeight, button.implicitHeight)
    Layout.minimumWidth: button.leftPadding + button.icon.width + button.rightPadding

    Controls.Label {
        id: summary
        objectName: "stats"
        anchors.verticalCenter: parent.verticalCenter
        visible: !stats.compact
        text: qsTr("Started %1 · Solved %2 · Streak %3").arg(stats.started).arg(stats.solved).arg(stats.streak)
    }

    TextMetrics {
        id: ratio
        font: button.font
        text: qsTr("%1 / %2").arg(stats.solved).arg(stats.started)
    }

    Controls.ToolButton {
        id: button
        objectName: "showStats"
        visible: stats.compact
        anchors.verticalCenter: parent.verticalCenter
        icon.name: "office-chart-bar"
        text: ratio.text
        display: ratio.advanceWidth + icon.width + spacing + leftPadding + rightPadding <= stats.width
            ? Controls.AbstractButton.TextBesideIcon : Controls.AbstractButton.IconOnly
        Accessible.name: qsTr("Statistics")
        Accessible.description: summary.text
        Controls.ToolTip.visible: hovered && !details.visible
        Controls.ToolTip.text: summary.text
        onClicked: details.open()
    }

    Controls.Popup {
        id: details
        objectName: "statsDetails"
        y: -height
        focus: true
        contentItem: GridLayout {
            columns: 2
            Controls.Label { text: qsTr("Started") }
            Controls.Label { text: stats.started; font.bold: true; Layout.alignment: Qt.AlignRight }
            Controls.Label { text: qsTr("Solved") }
            Controls.Label { text: stats.solved; font.bold: true; Layout.alignment: Qt.AlignRight }
            Controls.Label { text: qsTr("Streak (days)") }
            Controls.Label { text: stats.streak; font.bold: true; Layout.alignment: Qt.AlignRight }
        }
    }

    onCompactChanged: if (!compact) details.close()
}
