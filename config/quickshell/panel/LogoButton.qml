import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.core

PanelPill {
    id: root

    signal activated

    // Show the running distribution's mark; Ubuntu stays the default.
    property bool debian: false

    FileView {
        id: osRelease
        path: "/etc/os-release"
        printErrors: false
        onLoaded: root.debian = /^ID="?debian"?$/m.test(osRelease.text())
    }

    Layout.preferredWidth: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    hovered: logoMouse.containsMouse

    Image {
        id: logoImage

        anchors.centerIn: parent
        width: Theme.scaledSize(24)
        height: Theme.scaledSize(24)
        source: Qt.resolvedUrl(root.debian ? "../assets/debian-logo.svg" : "../assets/ubuntu-logo.svg")
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
    }

    UiText {
        anchors.centerIn: parent
        visible: logoImage.status === Image.Error
        text: root.debian ? "DEB" : "UBU"
        color: Theme.accent
        font.pixelSize: Theme.tinyFontSize
        font.bold: true
    }

    MouseArea {
        id: logoMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
