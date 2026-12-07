pragma Singleton
// ════════════════════════════════════════════════════════════════════
// Time.qml: ported from the old build (modules/homeManager/quickshell)
// CHANGED: colours come from SolanoidColors.qml (generated from the colors module)
// ════════════════════════════════════════════════════════════════════
import Quickshell
import QtQuick

Singleton {
  id: root

  readonly property string popupTime: Qt.formatDateTime(clock.date, "hh:mm:ss AP")
  readonly property string popupDate: Qt.formatDateTime(clock.date, "dddd, MMMM d")

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }
}
