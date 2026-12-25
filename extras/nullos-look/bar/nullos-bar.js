// The nullos floating bar (desktop handoff): Null start, Task View, pinned apps,
// cpu / ram / temperature, system tray (network, volume, brightness, battery), clock.
// Replaces any existing panels. ALIGN is put in front of this script by null-bar.
panels().forEach(function (p) { p.remove(); });

var bar = new Panel;
bar.location = "bottom";
bar.height = 56;
bar.floating = true;
bar.lengthMode = "fit";
bar.alignment = ALIGN;
bar.hiding = "none";

function add(plugin, groups) {
  var w = bar.addWidget(plugin);
  for (var g in groups) {
    w.currentConfigGroup = [g];
    for (var k in groups[g]) w.writeConfig(k, groups[g][k]);
  }
  return w;
}
function stat(title, sensor) {
  return add("org.kde.plasma.systemmonitor", {
    Appearance: { chartFace: "org.kde.ksysguard.textonly", title: title, showTitle: false },
    Sensors: { highPrioritySensorIds: JSON.stringify([sensor]) },
    SensorLabels: (function () { var l = {}; l[sensor] = title; return l; })()   // "cpu 0.3%", not "Total Usage"
  });
}

add("org.kde.plasma.kickoff", { General: { icon: "nullos-start" } });
add("org.kde.plasma.icon", { General: { url: "file:///usr/share/applications/nullos-taskview.desktop" } });
add("org.kde.plasma.icontasks", { General: {
  launchers: ["applications:org.kde.konsole.desktop",
              "applications:null-file-phosphor.desktop",
              "applications:org.kde.spectacle.desktop"],
  showOnlyCurrentDesktop: false } });
stat("cpu", "cpu/all/usage");
stat("ram", "memory/physical/usedPercent");
stat("temp", "cpu/all/averageTemperature");
add("org.kde.plasma.systemtray", {});
add("org.kde.plasma.digitalclock", { Appearance: {
  showDate: true, dateDisplayFormat: "BelowTime", dateFormat: "custom", customDateFormat: "dd / MM",
  use24hFormat: 2, autoFontAndSize: false, fontFamily: "JetBrains Mono", fontWeight: 700 } });
