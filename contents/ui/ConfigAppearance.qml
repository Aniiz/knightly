import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    id: page

    property string cfg_lightSquare
    property string cfg_darkSquare
    property string cfg_lightSquareDefault: "#f3e2c6"
    property string cfg_darkSquareDefault: "#b88865"
    // Plasma assigns every setting to the page, including this one.
    property string cfg_progress
    property string cfg_progressDefault

    Kirigami.FormLayout {
        KQuickControls.ColorButton {
            Kirigami.FormData.label: qsTr("Light squares:")
            dialogTitle: qsTr("Light squares")
            color: page.cfg_lightSquare
            onAccepted: color => page.cfg_lightSquare = color.toString()
        }

        KQuickControls.ColorButton {
            Kirigami.FormData.label: qsTr("Dark squares:")
            dialogTitle: qsTr("Dark squares")
            color: page.cfg_darkSquare
            onAccepted: color => page.cfg_darkSquare = color.toString()
        }

        Controls.Button {
            text: qsTr("Restore original colors")
            icon.name: "edit-reset"
            enabled: page.cfg_lightSquare !== page.cfg_lightSquareDefault
                || page.cfg_darkSquare !== page.cfg_darkSquareDefault
            onClicked: {
                page.cfg_lightSquare = page.cfg_lightSquareDefault
                page.cfg_darkSquare = page.cfg_darkSquareDefault
            }
        }

        Controls.Label {
            Layout.maximumWidth: 18 * Kirigami.Units.gridUnit
            wrapMode: Text.Wrap
            text: qsTr("Very dark colors are lightened on the board so the black pieces stay visible.")
        }
    }
}
