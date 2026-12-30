import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower

// Every battery there is, and settings.json. Shared by the widget and its settings.
FileView {
  id: file

  readonly property alias values: adapter
  // Plain values, as a device that disconnects while its row holds it can crash the shell.
  readonly property var batteries: {
    var cells = UPower.devices.values.filter(device => device.ready && device.isPresent && device.type !== UPowerDeviceType.LinePower)
    var paired = Bluetooth.devices.values.filter(device => device.paired)
    // UPower's path for a Bluetooth battery has the address in it, as dev_AA_BB_… or hid-aa:bb:….
    var isFor = (cell, device) => cell.nativePath.toUpperCase().replace(/_/g, ":").includes(device.address)
    var rows = cells.filter(cell => !paired.some(device => isFor(cell, device))).map(cell => row(cell, null))
      .concat(paired.map(device => row(cells.find(cell => isFor(cell, device)), device)))
    return rows.sort((a, b) => b.laptop - a.laptop || a.name.localeCompare(b.name)) // sort() alone shuffles equals
  }

  // At least one of the two is there. A percent below 0 is not known.
  function row(cell, device) {
    var laptop = cell?.isLaptopBattery ?? false
    var level = cell ? cell.percentage : device.connected && device.batteryAvailable ? device.battery : -1
    return {
      key: laptop ? "laptop" : device ? device.address : cell.model, // what the settings hide it by
      name: laptop ? "Laptop" : device ? device.name : cell.model,
      icon: laptop ? "󰌢" : iconFor((device ? device.icon : UPowerDeviceType.toString(cell.type)).toLowerCase()),
      percent: level < 0 ? -1 : Math.round(level * 100),
      charging: cell?.state === UPowerDeviceState.Charging,
      connected: device?.connected ?? true,
      laptop: laptop
    }
  }

  function iconFor(kind) {
    var icons = [["mouse", "󰍽"], ["keyboard", "󰌌"], ["headset", "󰋎"], ["headphone", "󰋋"], ["speaker", "󰓃"], ["audio", "󰓃"],
      ["phone", "󰄜"], ["tablet", "󰓶"], ["pen", "󰏫"], ["gaming", "󰊗"]]
    return (icons.find(icon => kind.includes(icon[0])) ?? ["", "󰁹"])[1]
  }

  path: Quickshell.env("WICHY_STORE") + "/batteries/settings.json"
  blockLoading: true
  blockWrites: true // or a reload undoes a quick second change
  atomicWrites: true
  watchChanges: true
  printErrors: false // absent until the first change
  onFileChanged: reload()

  JsonAdapter {
    id: adapter
    property bool showPercentage: true
    property list<string> hidden: [] // keys, so that a newly paired device shows
  }
}
