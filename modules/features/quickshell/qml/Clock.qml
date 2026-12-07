// ════════════════════════════════════════════════════════════════════
// Clock.qml: ported from the old build (modules/homeManager/quickshell)
// CHANGED: colours come from SolanoidColors.qml (generated from the colors module)
// ════════════════════════════════════════════════════════════════════
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
  id: root

  property bool popupVisible: false

  IpcHandler {
    target: "clock"

    function toggle(): bool {
      root.popupVisible = !root.popupVisible;
      return root.popupVisible;
    }

    function show(): void {
      root.popupVisible = true;
    }

    function hide(): void {
      root.popupVisible = false;
    }

    function isVisible(): bool {
      return root.popupVisible;
    }
  }

Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      visible: root.popupVisible
      color: "transparent"
      focusable: false
      aboveWindows: true
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "quickshell-clock"

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      mask: Region { item: clockBox }

      Rectangle { id: clockBox
        anchors.centerIn: parent
        radius: 12
        color: SolanoidColors.backgroundTranslucent
        border.width: 1
        border.color: SolanoidColors.borderTranslucent
        width: 360
        height: 140

        Column {
          spacing: 8
          anchors.centerIn: parent

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.popupTime
            color: SolanoidColors.foreground
            font.pixelSize: 40
            font.bold: true
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.popupDate
            color: SolanoidColors.foregroundAccent
            font.pixelSize: 19
          }
        }
      }
    }
  }
}
