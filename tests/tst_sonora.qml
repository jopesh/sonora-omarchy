import QtQuick
import QtTest
import "../Sonora.js" as Sonora

// Run: QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests
// (from the plugin folder). No player, bar or bus is needed.
TestCase {
  name: "Sonora"

  function test_findPlayer_picksOnlySonora() {
    var spotify = { dbusName: "org.mpris.MediaPlayer2.spotify" }
    var lookalike = { dbusName: "org.mpris.MediaPlayer2.sonora.evil" }
    var sonora = { dbusName: "org.mpris.MediaPlayer2.sonora" }
    compare(Sonora.findPlayer([spotify, lookalike, sonora]), sonora)
    compare(Sonora.findPlayer([spotify, lookalike]), null)
    compare(Sonora.findPlayer([]), null)
    compare(Sonora.findPlayer(null), null)
    compare(Sonora.findPlayer([null, undefined, sonora]), sonora)
  }

  function test_neutralizeMarkup_leavesNoMarkupCharacters() {
    var inputs = [
      '<img src="https://t.example/p">',
      '<a href="https://evil.example">Click</a>',
      "&lt;b&gt;bold&lt;/b&gt;",
      "&#60;b&#62;",
      "<b>Title</b> & <i>Artist</i>"
    ]
    for (var i = 0; i < inputs.length; i++) {
      var out = Sonora.neutralizeMarkup(inputs[i])
      verify(out.indexOf("<") === -1, out)
      verify(out.indexOf(">") === -1, out)
      verify(out.indexOf("&") === -1, out)
    }
    compare(Sonora.neutralizeMarkup("Plain Title"), "Plain Title")
    compare(Sonora.neutralizeMarkup(undefined), "")
  }

  function test_tooltip() {
    compare(Sonora.tooltip("Song", "Band", "Sonora"), "Song — Band")
    compare(Sonora.tooltip("Song", "", "Sonora"), "Song")
    compare(Sonora.tooltip("", "Band", "Sonora"), "Sonora")
    compare(Sonora.tooltip(undefined, undefined, "Sonora"), "Sonora")
    compare(Sonora.tooltip("   ", "Band", "Sonora"), "Sonora")
    var t = Sonora.tooltip('<img src="https://t.example/p">', "<b>x</b>", "Sonora")
    verify(t.indexOf("<") === -1 && t.indexOf(">") === -1 && t.indexOf("&") === -1, t)
  }

  function test_tooltip_isBounded() {
    var long = new Array(5001).join("x")
    verify(Sonora.tooltip(long, long, "Sonora").length <= Sonora.MAX_TEXT * 2 + 5)
  }

  function test_clean_stripsControlAndBidi() {
    compare(Sonora.clean("a\nb\tc"), "a b c")
    compare(Sonora.clean("evil\u202Etxt.exe"), "evil txt.exe")
    compare(Sonora.clean("x\u2028y\u0000z"), "x y z")
    compare(Sonora.clean("  spaced   out  "), "spaced out")
    compare(Sonora.clean(null), "")
    compare(Sonora.clean(42), "42")
  }

  function test_clean_bounds() {
    var out = Sonora.clean(new Array(1001).join("a"), 10)
    compare(out, "aaaaaaaaaa…")
    // Never split a surrogate pair at the cut.
    var emoji = Sonora.clean("aaaaaaaaa\ud83c\udf4e", 10)
    compare(emoji, "aaaaaaaaa…")
    compare(Sonora.clean("short", 10), "short")
  }

  function test_artUrl_onlyHttpAndFile() {
    compare(Sonora.artUrl("https://is1-ssl.mzstatic.com/image/thumb/x/600x600bb.jpg"),
            "https://is1-ssl.mzstatic.com/image/thumb/x/600x600bb.jpg")
    compare(Sonora.artUrl("http://example.com/a.png"), "http://example.com/a.png")
    compare(Sonora.artUrl("file:///home/u/.cache/art.png"), "file:///home/u/.cache/art.png")
    compare(Sonora.artUrl("FILE:///tmp/a.png"), "FILE:///tmp/a.png")
    compare(Sonora.artUrl("javascript:alert(1)"), "")
    compare(Sonora.artUrl("data:image/png;base64,AAAA"), "")
    compare(Sonora.artUrl("qrc:/x.png"), "")
    compare(Sonora.artUrl("image://provider/x"), "")
    compare(Sonora.artUrl("ftp://example.com/a.png"), "")
    compare(Sonora.artUrl("file://remotehost/a.png"), "")
    compare(Sonora.artUrl("https:///nohost"), "")
    compare(Sonora.artUrl("https://ex ample.com/a.png"), "")
    compare(Sonora.artUrl("https://example.com/a.png\n"), "")
    compare(Sonora.artUrl("https://example.com/" + new Array(3000).join("a")), "")
    compare(Sonora.artUrl(""), "")
    compare(Sonora.artUrl(undefined), "")
  }

  function test_formatTime() {
    compare(Sonora.formatTime(0), "0:00")
    compare(Sonora.formatTime(5.9), "0:05")
    compare(Sonora.formatTime(65), "1:05")
    compare(Sonora.formatTime(600), "10:00")
    compare(Sonora.formatTime(3725), "1:02:05")
    compare(Sonora.formatTime(-3), "0:00")
    compare(Sonora.formatTime(NaN), "0:00")
    compare(Sonora.formatTime(Infinity), "0:00")
    compare(Sonora.formatTime(1e12), "99:59:59")
  }

  function test_formatTime_usesLanguageDigits() {
    var arabic = "٠١٢٣٤٥٦٧٨٩"
    function digit(n) { return String(n).replace(/[0-9]/g, function(d) { return arabic[d] }) }
    compare(Sonora.formatTime(65, digit), "١:٠٥")
  }

  function test_progress() {
    compare(Sonora.progress(30, 120), 0.25)
    compare(Sonora.progress(200, 120), 1)
    compare(Sonora.progress(-5, 120), 0)
    compare(Sonora.progress(10, 0), 0)
    compare(Sonora.progress(NaN, 120), 0)
  }

  function test_togglePlayback() {
    var calls = []
    var p = {
      isPlaying: true, canTogglePlaying: false, canPlay: true, canPause: true,
      togglePlaying: function() { calls.push("toggle") },
      play: function() { calls.push("play") },
      pause: function() { calls.push("pause") }
    }
    verify(Sonora.togglePlayback(p))
    p.isPlaying = false
    verify(Sonora.togglePlayback(p))
    p.canTogglePlaying = true
    verify(Sonora.togglePlayback(p))
    compare(calls, ["pause", "play", "toggle"])
    verify(!Sonora.togglePlayback(null))
    verify(!Sonora.togglePlayback({ isPlaying: false, canPlay: false, canPause: false, canTogglePlaying: false }))
    verify(!Sonora.canToggle(null))
  }

  function test_keyAction() {
    compare(Sonora.keyAction(Qt.Key_Space, 0), "toggle")
    compare(Sonora.keyAction(Qt.Key_K, Qt.NoModifier), "toggle")
    compare(Sonora.keyAction(Qt.Key_Left, 0), "previous")
    compare(Sonora.keyAction(Qt.Key_J, 0), "previous")
    compare(Sonora.keyAction(Qt.Key_Right, 0), "next")
    compare(Sonora.keyAction(Qt.Key_L, 0), "next")
    compare(Sonora.keyAction(Qt.Key_Return, 0), "show")
    compare(Sonora.keyAction(Qt.Key_Enter, Qt.KeypadModifier), "show")
    compare(Sonora.keyAction(Qt.Key_O, 0), "show")
    compare(Sonora.keyAction(Qt.Key_Escape, 0), "close")
    compare(Sonora.keyAction(Qt.Key_Tab, 0), "nextPanel")
    compare(Sonora.keyAction(Qt.Key_Tab, Qt.ShiftModifier), "previousPanel")
    compare(Sonora.keyAction(Qt.Key_Backtab, Qt.ShiftModifier), "previousPanel")
    compare(Sonora.keyAction(Qt.Key_A, 0), "")
    compare(Sonora.keyAction(Qt.Key_Q, 0), "")
    // Shift is fine; Ctrl, Alt and Super belong to the shell.
    compare(Sonora.keyAction(Qt.Key_Space, Qt.ShiftModifier), "toggle")
    compare(Sonora.keyAction(Qt.Key_Right, Qt.ControlModifier), "")
    compare(Sonora.keyAction(Qt.Key_Space, Qt.AltModifier), "")
    compare(Sonora.keyAction(Qt.Key_L, Qt.MetaModifier), "")
  }

  function test_previousAndNext_onlyWhenOffered() {
    var calls = []
    var p = {
      canGoPrevious: true, canGoNext: false,
      previous: function() { calls.push("previous") },
      next: function() { calls.push("next") }
    }
    verify(Sonora.previous(p))
    verify(!Sonora.next(p))
    p.canGoNext = true
    verify(Sonora.next(p))
    compare(calls, ["previous", "next"])
    verify(!Sonora.previous(null))
    verify(!Sonora.next(undefined))
  }

  function test_marqueeDuration() {
    compare(Sonora.marqueeDuration(300, 30), 10000)
    compare(Sonora.marqueeDuration(10, 30), 1000)
    compare(Sonora.marqueeDuration(0, 30), 1000)
    compare(Sonora.marqueeDuration(300, 0), 1000)
    compare(Sonora.marqueeDuration(NaN, 30), 1000)
  }

  function test_keyAction_shuffleAndRepeat() {
    compare(Sonora.keyAction(Qt.Key_S, 0), "shuffle")
    compare(Sonora.keyAction(Qt.Key_R, 0), "repeat")
    compare(Sonora.keyAction(Qt.Key_S, Qt.ControlModifier), "")
    compare(Sonora.keyAction(Qt.Key_R, Qt.MetaModifier), "")
  }

  function test_seekTarget() {
    compare(Sonora.seekTarget(50, 100, 200), 100)
    compare(Sonora.seekTarget(0, 100, 200), 0)
    compare(Sonora.seekTarget(-20, 100, 200), 0)
    // The far edge stops a second short, so a click there doesn't skip.
    compare(Sonora.seekTarget(100, 100, 200), 199)
    compare(Sonora.seekTarget(500, 100, 200), 199)
    compare(Sonora.seekTarget(50, 0, 200), -1)
    compare(Sonora.seekTarget(50, 100, 0), -1)
    compare(Sonora.seekTarget(NaN, 100, 200), -1)
    compare(Sonora.seekTarget(50, 100, NaN), -1)
  }

  function test_seek_onlyWhenOffered() {
    var p = { canSeek: false, position: 5 }
    verify(!Sonora.seek(p, 30))
    compare(p.position, 5)
    p.canSeek = true
    verify(Sonora.seek(p, 30))
    compare(p.position, 30)
    verify(!Sonora.seek(p, -1))
    compare(p.position, 30)
    verify(!Sonora.seek(null, 10))
  }

  function test_toggleShuffle() {
    var p = { shuffleSupported: true, shuffle: false }
    verify(Sonora.toggleShuffle(p))
    compare(p.shuffle, true)
    verify(Sonora.toggleShuffle(p))
    compare(p.shuffle, false)
    p.shuffleSupported = false
    verify(!Sonora.toggleShuffle(p))
    compare(p.shuffle, false)
    verify(!Sonora.toggleShuffle(null))
  }

  function test_repeatCycle() {
    compare(Sonora.nextLoop(Sonora.LOOP_NONE), Sonora.LOOP_PLAYLIST)
    compare(Sonora.nextLoop(Sonora.LOOP_PLAYLIST), Sonora.LOOP_TRACK)
    compare(Sonora.nextLoop(Sonora.LOOP_TRACK), Sonora.LOOP_NONE)
    compare(Sonora.nextLoop(undefined), Sonora.LOOP_NONE)
    var p = { loopSupported: true, loopState: Sonora.LOOP_NONE }
    verify(Sonora.cycleRepeat(p))
    compare(p.loopState, Sonora.LOOP_PLAYLIST)
    p.loopSupported = false
    verify(!Sonora.cycleRepeat(p))
    compare(p.loopState, Sonora.LOOP_PLAYLIST)
  }

  function test_repeatGlyphAndKey() {
    compare(Sonora.repeatGlyph(Sonora.LOOP_NONE), "\u{F0457}")
    compare(Sonora.repeatGlyph(Sonora.LOOP_PLAYLIST), "\u{F0456}")
    compare(Sonora.repeatGlyph(Sonora.LOOP_TRACK), "\u{F0458}")
    compare(Sonora.repeatKey(Sonora.LOOP_NONE), "repeat.off")
    compare(Sonora.repeatKey(Sonora.LOOP_PLAYLIST), "repeat.all")
    compare(Sonora.repeatKey(Sonora.LOOP_TRACK), "repeat.track")
  }

  function test_showCommand_isFixed() {
    // Nothing from the player is ever spliced into the command the bar runs.
    compare(Sonora.SHOW_COMMAND, "omarchy-launch-or-focus '^sonora$' -- uwsm-app -- sonora.desktop")
  }
}
