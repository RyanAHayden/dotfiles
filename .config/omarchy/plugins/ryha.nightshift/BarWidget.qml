import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Red moon while Nightshift runs, dimmed while paused, hidden when idle. Click for the tasks and Pause / Stop.
// All the work is in nightshift-ctl, kept with the Nightshift install.
BarWidget {
  id: root
  moduleName: "ryha.nightshift"

  readonly property string home: Quickshell.env("HOME") + "/.local/share/nightshift"
  property string ctl: home + "/bin/nightshift-ctl"
  property string runState: "idle"
  property var jobs: []
  property bool popupOpen: false
  readonly property bool paused: runState === "paused"

  function close() { popupOpen = false }
  function act(verb) {
    if (action.running) return
    action.command = [ctl, verb]
    action.running = true
  }

  visible: runState !== "idle"
  onVisibleChanged: if (!visible) close()
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Polls while idle too: a run can start from the weekly timer or a terminal.
  Timer {
    interval: 5000; repeat: true; running: true; triggeredOnStart: true
    onTriggered: status.running = true
  }
  Process {
    id: status
    command: [root.ctl, "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = text.trim().split("\n")
        if (["idle", "running", "paused"].indexOf(lines[0]) < 0) return
        root.runState = lines[0]
        root.jobs = lines.slice(1, 13).map(l => l.slice(0, 80))
      }
    }
  }
  Process { id: action; onExited: status.running = true }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰖔"
    active: !root.paused
    dimmed: root.paused
    tooltipText: root.paused ? strings.t("paused") : strings.t("running")
    onPressed: root.popupOpen = !root.popupOpen
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: root.paused ? strings.t("paused") : strings.t("running")
        color: root.paused ? Commons.Color.popups.text : Commons.Color.urgent
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Text {
        visible: root.jobs.length > 0
        textFormat: Text.PlainText
        text: strings.tn("tasks", root.jobs.length).arg(Commons.I18n.formatNumber(root.jobs.length))
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Repeater {
        model: root.jobs
        Text {
          required property string modelData
          width: column.width
          textFormat: Text.PlainText
          elide: Text.ElideRight
          text: modelData
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }
      Item { width: 1; height: Style.space(4) }
      Row {
        spacing: Style.space(6)
        Button {
          bordered: true
          enabled: !action.running
          foreground: Commons.Color.popups.text
          iconText: root.paused ? "󰐊" : "󰏤"
          text: root.paused ? strings.t("resume") : strings.t("pause")
          onClicked: root.act(root.paused ? "resume" : "pause")
        }
        Button {
          bordered: true
          enabled: !action.running
          foreground: Commons.Color.urgent
          iconText: "󰓛"
          text: strings.t("stop")
          onClicked: root.act("stop")
        }
        Button {
          bordered: true
          foreground: Commons.Color.popups.text
          iconText: "󰝰"
          text: strings.t("findings")
          onClicked: { Quickshell.execDetached(["xdg-open", root.home + "/findings"]); root.close() }
        }
      }
    }
  }
}
