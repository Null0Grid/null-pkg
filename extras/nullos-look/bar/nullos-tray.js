// Second pass of null-bar setup: move the items the bar already shows into the tray's
// overflow popup. Runs after the tray exists, so its inner containment can be found.
var hide = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.battery",
            "org.kde.plasma.brightness", "org.kde.plasma.nightlight", "org.kde.plasma.clipboard",
            "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.keyboardlayout"];
panels().forEach(function (p) {
  p.widgets("org.kde.plasma.systemtray").forEach(function (t) {
    var box = desktopById(t.readConfig("SystrayContainmentId"));
    if (!box) { print("tray containment not found"); return; }
    box.currentConfigGroup = ["General"];
    box.writeConfig("hiddenItems", hide);
    box.reloadConfig();
    print("tray: " + hide.length + " items moved to the overflow");
  });
});
