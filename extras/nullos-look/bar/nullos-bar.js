// The nullos floating bar, laid out like the desktop mockup:
// Null start, Task View | Terminal, Null File, All apps, Screenshot | cpu/ram/temps 2x2 |
// network, vol/bri/bat stacked, tray | clock.  EDGE (bottom, left or right), STYLE (float or
// full), HIDING and START (kickoff, terminal, grid, rail or hud) are put in front of this
// script by null-bar.
panels().forEach(function (p) { p.remove(); });

var bar = new Panel;
bar.location = EDGE;                       // bottom, or up the left or right wall
bar.height = (EDGE == "bottom") ? 56 : 68;  // thickness; the side walls stack the readouts
bar.floating = (STYLE == "float");
bar.lengthMode = (STYLE == "full") ? "fill" : "fit";   // full: the whole wall, like Windows
bar.alignment = "center";
bar.hiding = HIDING;   // dodgewindows: slides away when a window covers it (full screen, maximized)

function add(plugin, groups) {
  var w = bar.addWidget(plugin);
  for (var g in groups) {
    w.currentConfigGroup = [g];
    for (var k in groups[g]) w.writeConfig(k, groups[g][k]);
  }
  return w;
}
function sep() { add("org.kde.plasma.marginsseparator", {}); }

// Each part of the bar, with its settings. ORDER (from null-bar, the order you left the bar
// in, remembered across rebuilds) lists them by plugin; "start" is whichever start menu is
// picked. Parts you added yourself come back too (with Plasma's default settings).
var DEFAULT_ORDER = ["start", "org.kde.plasma.icon", "sep", "org.kde.plasma.icontasks", "sep",
                     "org.nullos.stats", "sep", "org.kde.plasma.networkmanagement", "org.nullos.levels",
                     "org.kde.plasma.notifications", "org.kde.plasma.systemtray", "sep", "org.kde.plasma.digitalclock"];
var parts = {
  "start": function () {
    // the start menu: KDE's own (Kickoff), or Null Start in one of its looks (null-bar start)
    if (typeof START == "undefined" || START == "kickoff") add("org.kde.plasma.kickoff", { General: { icon: "nullos-start" } });
    else add("org.nullos.start", { General: { icon: "nullos-start", style: START } });
  },
  "org.kde.plasma.icon": function () { add("org.kde.plasma.icon", { General: { url: "file:///usr/share/applications/nullos-taskview.desktop" } }); },
  "sep": sep,
  "org.kde.plasma.icontasks": function () {
    add("org.kde.plasma.icontasks", { General: {
      // your pinned apps, kept across rebuilds; the first time, nullos's three
      launchers: (typeof LAUNCHERS != "undefined" && LAUNCHERS.length) ? LAUNCHERS :
                 ["applications:org.kde.konsole.desktop", "applications:null-file-phosphor.desktop",
                  "applications:org.kde.spectacle.desktop"],
      showOnlyCurrentDesktop: false } });
  },
  // notifications have their own place on the bar (out of the tray), so they can be moved too
  "org.kde.plasma.notifications": function () { add("org.kde.plasma.notifications", {}); },
  // the tray stays for the rest; null-bar hides the items the bar shows itself (in a second
  // pass, once Plasma has created the tray's inner containment)
  "org.kde.plasma.systemtray": function () { add("org.kde.plasma.systemtray", {}); },
  "org.kde.plasma.digitalclock": function () {
    add("org.kde.plasma.digitalclock", { Appearance: {
      showDate: true, dateDisplayFormat: "BelowTime", dateFormat: "custom", customDateFormat: "dd / MM",
      use24hFormat: 2, autoFontAndSize: false, fontFamily: "JetBrains Mono", fontWeight: 700 } });
  }
};
var order = (typeof ORDER != "undefined" && ORDER.length) ? ORDER : DEFAULT_ORDER;

// a full bar keeps its icons in the middle of the wall: a stretching spacer at each end
if (STYLE == "full") add("org.kde.plasma.panelspacer", {});
order.forEach(function (name) {
  if (parts[name]) parts[name]();
  else add(name, {});
});
if (STYLE == "full") add("org.kde.plasma.panelspacer", {});
