import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui

// Parakeet dictation indicator.
//
// The stock Dictation indicator follows `voxtype status --follow`; Parakeet has
// no follower process, but it writes its state to a file on every transition
// (see STATE_FILE in dictation_app.py), so watch that instead of polling.
//
// States: off (not running) | starting | idle | recording | transcribing
BarIndicator {
  id: root

  property string dictationState: "off"

  readonly property bool recording: dictationState === "recording"

  active: recording || dictationState === "transcribing"
  activeText: recording ? "󰑊" : "󰔟"   // record dot / timer-sand
  inactiveText: dictationState === "off" ? "" : "󰍬"  // microphone
  activeTooltipText: recording ? "Dictating — Super + D to stop" : "Transcribing…"
  inactiveTooltipText: dictationState === "off" ? "Dictation off" : "Dictation ready — Super + D"

  // The stock indicators render in the plain bar foreground (useActiveColor is
  // false in BarIndicator). A live microphone deserves to stand out, so opt
  // back in and pin it to red rather than the theme's urgent shade, which is
  // muted enough to miss.
  useActiveColor: true
  activeColor: "#ff4455"

  FileView {
    id: stateFile

    path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/parakeet-dictation.state"
    watchChanges: true
    printErrors: false

    // `text()` is stale inside the change signal, so route every path through
    // reload() -> onLoaded to read fresh content. The file is absent whenever
    // the app is not running, which is the "off" state rather than an error.
    onFileChanged: reload()
    onLoaded: root.dictationState = String(text()).trim() || "idle"
    onLoadFailed: root.dictationState = "off"
  }

  onPressed: function() {
    if (root.bar) root.bar.run("parakeet-toggle")
  }
}
