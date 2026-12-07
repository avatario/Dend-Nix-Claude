pragma Singleton
// ════════════════════════════════════════════════════════════════════
// NotificationService.qml: ported from the old build (modules/homeManager/quickshell)
// CHANGED: colours come from SolanoidColors.qml (generated from the colors module)
// ════════════════════════════════════════════════════════════════════
import Quickshell
import QtQuick 
import Quickshell.Services.Notifications

Singleton {
  id: root
  // single NotificationServer for the whole app
  property NotificationServer server: NotificationServer {
    id: notiServer
    keepOnReload: true
    actionsSupported: true
    actionIconsSupported: true
    imageSupported: true
    bodyImagesSupported: true
    bodyMarkupSupported: true
    bodyHyperlinksSupported: true
    persistenceSupported: true
    onNotification: notif => notif.tracked = true
  }
}
