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
//
// Left-click toggles dictation, right-click opens the settings TUI.
BarIndicator {
  id: root

  property string dictationState: "off"

  readonly property bool recording: dictationState === "recording"
  readonly property bool running: dictationState !== "off"

  // Stay in the active block whenever the app is up, not just while it records.
  // Inactive indicators are hidden until the bar is hovered, and an icon you
  // cannot see is an icon you cannot right-click for the settings TUI.
  active: running
  activeText: recording ? "󰑊"
            : (dictationState === "transcribing" || dictationState === "starting") ? "󰔟"
            : "󰍬"                       // record dot / timer-sand / microphone
  inactiveText: ""                                // nothing at all when not running
  activeTooltipText: recording ? "Dictating — Super + D to stop"
                   : dictationState === "transcribing" ? "Transcribing…"
                   : dictationState === "starting" ? "Loading the model…"
                   : "Dictation ready — Super + D\nRight-click for settings"
  inactiveTooltipText: "Dictation off"

  // The stock indicators render in the plain bar foreground (useActiveColor is
  // false in BarIndicator). Opt back in so a live microphone can go red, and
  // pin the shade rather than using the theme's urgent, which is muted enough
  // to miss. Every other state keeps the ordinary bar foreground.
  useActiveColor: true
  activeColor: recording ? "#ff4455" : root.foreground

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

  onPressed: function(button) {
    if (!root.bar) return
    if (button === Qt.RightButton)
      root.bar.run("omarchy-launch-floating-terminal-with-presentation parakeet-config")
    else
      root.bar.run("parakeet-toggle")
  }
}
