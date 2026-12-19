import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Sonora.js" as Sonora

// Sonora in the bar. While Sonora runs, this sits in the bar and drives it
// over MPRIS. Left click opens the now-playing card, middle click plays or
// pauses, right click brings Sonora's window back, and the wheel skips.
BarWidget {
  id: root
  moduleName: "jopesh.sonora"

  // Quickshell's player list is a live model; picking Sonora out of it
  // follows players coming and going without asking the bus again.
  readonly property var player: Sonora.findPlayer(Mpris.players ? Mpris.players.values : [])
  readonly property bool running: player !== null
  readonly property bool playing: running && !!player.isPlaying

  // `opened`, open() and close() are what the bar looks for to count this as
  // a panel: Super+Ctrl+<n> opens the nth one in the right section, and Tab
  // in an open panel moves to the next.
  property bool opened: false
  function open() { if (running) opened = true }
  function close() { opened = false }
  function toggle() { if (opened) close(); else open() }
  function switchPanel(direction) {
    return !!root.bar && typeof root.bar.switchPanelFrom === "function"
      && root.bar.switchPanelFrom(root, direction)
  }

  onRunningChanged: if (!running) opened = false

  function showWindow() {
    if (root.bar) root.bar.run(Sonora.SHOW_COMMAND)
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  visible: running
  implicitWidth: running ? button.implicitWidth : 0
  implicitHeight: running ? button.implicitHeight : 0

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F075A}"
    // Paused or stopped reads dimmer, as the shell's media widget does.
    foreground: {
      var fg = root.bar ? root.bar.barForeground : Commons.Color.foreground
      return root.playing ? fg : Qt.darker(fg, 1.5)
    }
    // The bar tooltip's text format is the bar's to choose, so the track
    // reaches it with its markup characters neutralized.
    tooltipText: root.player
      ? Sonora.tooltip(root.player.trackTitle, root.player.trackArtist, strings.t("tooltip.idle"))
      : ""
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.MiddleButton) Sonora.togglePlayback(root.player)
      else if (mouseButton === Qt.RightButton) root.showWindow()
      else root.toggle()
    }
  }

  // Up is back a track and down is on, as the shell's media widget scrolls.
  // A mouse wheel only: one swipe on a touchpad sends many small steps and
  // would skip through the queue.
  WheelHandler {
    target: null
    acceptedDevices: PointerDevice.Mouse
    onWheel: function(event) {
      if (!root.player) return
      if (event.angleDelta.y > 0) Sonora.previous(root.player)
      else if (event.angleDelta.y < 0) Sonora.next(root.player)
    }
  }

  // A KeyboardPanel, not a PopupCard: the bar's window never takes the
  // keyboard, so a popup of it can't either, and the card's keys need it.
  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.opened
    focusTarget: card
    contentWidth: popup.fittedContentWidth(card.implicitWidth)
    contentHeight: popup.fittedContentHeight(card.implicitHeight)

    NowPlayingCard {
      id: card
      width: parent.width
      player: root.player
      translations: strings
      fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
      live: root.opened
      onShowRequested: {
        root.showWindow()
        root.close()
      }
      onCloseRequested: root.close()
      onSwitchRequested: function(direction) { root.switchPanel(direction) }
    }
  }
}
