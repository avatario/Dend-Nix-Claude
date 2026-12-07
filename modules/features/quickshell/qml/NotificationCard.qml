// ════════════════════════════════════════════════════════════════════
// NotificationCard.qml: ported from the old build (modules/homeManager/quickshell)
// CHANGED: colours come from SolanoidColors.qml (generated from the colors module)
// ════════════════════════════════════════════════════════════════════
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets

Item { id: root

  required property Notification notification

  property real timeoutProgress: 1
  property int timeoutMs: notification.expireTimeout > 0 ? notification.expireTimeout * 1000 : 10000
  property int elapsedMs: 0

  property bool entering: true
  property bool exiting: false
  property string exitAction: ""

  implicitHeight: card.implicitHeight
  height: implicitHeight
  opacity: 0
  x: 24
  scale: 1
  transformOrigin: Item.Center

  Component.onCompleted: enterAnimation.start()

  // ── Icons ── CHANGED 2026-12-07 ("fix the icons in notifications")
  // Apps send an icon NAME ("audio-headphones"), a file PATH or a URL. Names are
  // looked up in the icon theme (solanoid sets Papirus-Dark); a name the theme
  // lacks gives "" (icon hidden) instead of Qt's magenta/black "missing" square.
  function iconSource(src) {
    if (!src) return "";
    const s = src.toString();
    if (s.startsWith("/")) return "file://" + s;
    if (s.startsWith("image://icon/")) return Quickshell.iconPath(s.substring(13), true);
    if (s.indexOf("://") >= 0) return s;
    return Quickshell.iconPath(s, true);
  }
  // header: the notification's own image, else the app's icon
  readonly property string headerIcon: iconSource(notification.image)
    || iconSource(notification.appIcon) || iconSource(notification.desktopEntry)
  // body picture (profile photos, album art): real images only, not theme icons
  readonly property string bodyImage: (notification.image
    && !notification.image.toString().startsWith("image://icon/")) ? iconSource(notification.image) : ""

  function beginExit(action) {
    if (!root.exiting) {
      root.exitAction = action || "";
      root.exiting = true;
      enterAnimation.stop();
      progressTimer.stop();
      expiryTimer.stop();
      exitAnimation.start();
    }
  }

  RetainableLock { id: notificationLock
    object: root.notification
    locked: true

    onDropped: {
      if (!root.exiting) {
        root.exiting = true;
        progressTimer.stop();
        expiryTimer.stop();
        exitAnimation.start();
      }
    }
  }

  function urgencyColor() {
    switch (notification.urgency) {
    case NotificationUrgency.Critical:
      return SolanoidColors.red;
    case NotificationUrgency.Low:
      return SolanoidColors.midtone;
    default:
      return SolanoidColors.accent;
    }
  }

  ParallelAnimation { id: enterAnimation
    onStarted: root.entering = true
    onFinished: root.entering = false

    NumberAnimation {
      target: root
      property: "opacity"
      from: 0
      to: 1
      duration: 1
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: root
      property: "x"
      from: card.width
      to: 0
      duration: 180
      easing.type: Easing.OutCubic
    }
  }

  ParallelAnimation { id: exitAnimation

    NumberAnimation {
      target: root
      property: "opacity"
      to: 0
      duration: 120
      easing.type: Easing.InCubic
    }

    NumberAnimation {
      target: root
      property: "scale"
      to: 0
      duration: 160
      easing.type: Easing.InCubic
    }

    onFinished: {
      if (root.exitAction === "dismiss") {
        notification.dismiss();
      } else if (root.exitAction === "expire") {
        notification.expire();
      }
      notificationLock.locked = false
    }
  }

  Rectangle { id: card
    anchors {
      left: parent.left
      right: parent.right
      margins: 10
    }

    implicitHeight: contentColumn.implicitHeight + 16

    radius: 12
    color: SolanoidColors.backgroundTranslucent
    border.width: 2
    border.color: root.urgencyColor()

    Column { id: contentColumn
      spacing: 8

      anchors {
        left: parent.left
        right: parent.right
        top: parent.top
        margins: 9
      }

      Row { id: headerRow
        spacing: 8

        width: parent.width
        height: Math.max(notifIcon.visible ? notifIcon.height : 0, headerText.implicitHeight)
        visible: summaryLine.visible || appRow.visible || notifIcon.visible
        //anchors.verticalCenter: parent.verticalCenter

        Image { id: notifIcon
          //width: visible ? 28 : 0
          height: Math.max(headerText.implicitHeight, 32)
          width: height
          //source: Quickshell.iconPath(notification.image, true)
          //source: notificationImage.visible ? "" : root.iconSource(notification.appIcon || notification.desktopEntry, "dialog-information")
          source: root.headerIcon
          sourceSize.width: 64
          sourceSize.height: 64
          //Text {text: parent.source; font.pixelSize:16; color:"#FF00FF"; width: parent.parent.width; visible: true}
          visible: source != "" && status !== Image.Error
          anchors.verticalCenter: parent.verticalCenter
        }

        Column { id: headerText
          spacing: 0
          width: headerRow.width - notifIcon.width - (notifIcon.visible ? headerRow.spacing : 0)

          anchors.verticalCenter: parent.verticalCenter
          visible: summaryLine.visible || appRow.visible

          Text { id: summaryLine
            width: parent.width
            text: notification.summary
            visible: text.length > 0
            font.pointSize: 12
            font.bold: true
            color: SolanoidColors.accent
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.WordWrap
            verticalAlignment: Text.AlignVCenter
          }

          Row { id: appRow

            anchors.left: parent.left
            anchors.leftMargin: 10
            spacing: 2
            width: parent.width - 2
            //height: implicitHeight
            //visible: notification.appName.length > 0 || appIcon.visible

            IconImage { id: appIcon
              //visible: status === Image.Ready
              width: status === Image.Ready ? 14 : 0
              //width: visible ? 14 : 0
              height: width
              //Rectangle { width: parent.width; height: parent.height; color:"#FF00FF"}
              //source: Quickshell.iconPath(notification.appIcon || notification.desktopEntry, "image-missing")
              source: root.iconSource(notification.appIcon || notification.desktopEntry)
              //source: notification.appIcon || notification.desktopEntry
              //visible: source != ""
              //Text {text: parent.source; font.pixelSize:16; color:"#FF00FF"; width: parent.parent.width}
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              width: appRow.width - appIcon.width - (appIcon.visible ? appRow.spacing : 0)
              text: notification.appName || "Unknown app"
              font.pixelSize: 10
              color: SolanoidColors.foregroundAccent
              elide: Text.ElideRight
              verticalAlignment: Text.AlignVCenter
            }
          }
        }
      }

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        height: 2
        color: SolanoidColors.panel

        Rectangle {
          anchors.left: parent.left
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          width: parent.width * root.timeoutProgress
          color: root.urgencyColor()
        }
      }

      Row { id: contentRow
        spacing: 10
        anchors.left: parent.left
        anchors.right: parent.right

        Item { id: imageFrame
          //width: 64
          width: notificationImage.visible ? 64 : 0
          height: width
          visible: width > 0
          Image { id: notificationImage
            anchors.fill: parent
            //source: root.imageSource(notification.image)
            source: root.bodyImage
            //visible: status === Image.Ready
            //visible: source.length > 0
            visible: source !== "" && status !== Image.Error
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
            sourceSize.width: 128
            sourceSize.height: 128
          }

        }


        Text { id: bodyText
          width: contentRow.width - imageFrame.width - (imageFrame.visible ? contentRow.spacing : 0)
          text: notification.body
          visible: text.length > 0
          font.pointSize: 11
          color: SolanoidColors.foreground
          wrapMode: Text.WordWrap
          textFormat: Text.AutoText
          linkColor: SolanoidColors.accent
        }

      }

      Row { id: actionRow
        spacing: 6
        visible: notification.actions.length > 0
        width: parent.width

        Repeater {
          model: notification.actions

          delegate: Button {
            required property var modelData
            width: (actionRow.width - (notification.actions.length - 1) * actionRow.spacing) / notification.actions.length
            height: 30
            padding: 6

            onClicked: modelData.invoke()

            contentItem: Row {
              spacing: 6
              anchors.centerIn: parent

              Text {
                text: modelData.text
                color: SolanoidColors.foreground
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
              }
            }

            background: Rectangle {
              color: parent.down ? SolanoidColors.selection : SolanoidColors.panel
              radius: 6
              border.width: 1
              border.color: SolanoidColors.midtone
            }
          }
        }
      }

      Button {
        anchors.left: parent.left
        anchors.right: parent.right
        height: 30
        text: "Dismiss"
        onClicked: root.beginExit("dismiss")

        contentItem: Text {
          text: parent.text
          color: SolanoidColors.foreground
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
          color: parent.down ? SolanoidColors.selection : SolanoidColors.panel
          radius: 6
          border.width: 1
          border.color: SolanoidColors.midtone
        }
      }
    }
  }

  Timer { id: progressTimer
    interval: 1000 / 60
    running: true
    repeat: true
    onTriggered: {
      root.elapsedMs = Math.min(root.elapsedMs + interval, root.timeoutMs);
      root.timeoutProgress = Math.max(0, 1 - root.elapsedMs / root.timeoutMs);
    }
  }

  Timer { id: expiryTimer
    // interval: (notification.expireTimeout > 0 ? notification.expireTimeout*1000 : 5000)
    interval: root.timeoutMs
    running: true
    repeat: false
    onTriggered: root.beginExit("expire")
  }
}
