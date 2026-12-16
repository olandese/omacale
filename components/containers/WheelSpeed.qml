import QtQuick
import "../.."

// Settings › Motion › Scroll speed (appearance.scrollSpeed) for Omacale's own
// scroll views (MFlickable, MListView and the Fade* ones built on them). Qt
// has no property for it: a Flickable scrolls a wheel notch by
// wheelScrollLines × 24 px and a touchpad by the pixels it reports, and
// Hyprland's touchpad scroll_factor (Omarchy's 0.4) is the only scale on
// those. So at any other speed this takes the vertical wheel events first
// and scrolls the view itself; at 1 it is off, and Qt's (Caelestia's)
// scrolling is untouched.
//
// It sits under the view's content (z -1), so a slider or a nested view in
// the content still gets the wheel first, and an event it can't use (the view
// is already at that end) is passed on to whatever is behind.
MouseArea {
  id: root

  required property Flickable view
  readonly property real speed: Config.o.appearance.scrollSpeed
  readonly property bool vertical: view.flickableDirection === Flickable.VerticalFlick
    || view.flickableDirection === Flickable.HorizontalAndVerticalFlick
    || (view.flickableDirection === Flickable.AutoFlickDirection && view.contentHeight !== view.height)

  parent: view
  anchors.fill: parent
  z: -1
  enabled: speed > 0 && speed !== 1 && vertical && view.interactive
  acceptedButtons: Qt.NoButton

  onWheel: function(e) {
    const v = root.view
    // Qt's own test: pixels from a touchpad mid-gesture, else wheel notches.
    const touchpad = e.pixelDelta.y !== 0 && e.phase !== Qt.NoScrollPhase
    const dy = touchpad ? e.pixelDelta.y : e.angleDelta.y / 120 * (Qt.styleHints.wheelScrollLines || 3) * 24
    const top = v.originY - v.topMargin
    const bottom = Math.max(top, v.originY + v.contentHeight + v.bottomMargin - v.height)
    const from = !touchpad && glide.running ? glide.to : v.contentY
    const to = Math.max(top, Math.min(bottom, from - dy * root.speed))
    if (dy === 0 || to === from) {
      e.accepted = false
      return
    }
    v.cancelFlick()
    if (touchpad) {
      // Follow the fingers, as Qt does.
      glide.stop()
      v.contentY = to
    } else {
      // Glide to the notch's place, as Qt's own wheel scroll does; notches
      // arriving mid-glide add to where it is heading.
      glide.to = to
      glide.restart()
    }
  }

  Anim {
    id: glide
    target: root.view
    property: "contentY"
    type: "standardSmall"
  }
}
