// Second pass of null-bar setup: move the items the bar already shows into the tray's
// overflow popup. The tray keeps its items in an inner containment of type
// org.kde.plasma.private.systemtray; find it by type, since its id isn't always saved.
var hide = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.battery",
            "org.kde.plasma.brightness", "org.kde.plasma.nightlight", "org.kde.plasma.clipboard",
            "org.kde.plasma.manage-inputmethod", "org.kde.kscreen", "org.kde.plasma.keyboardlayout"];
var found = 0;
for (var id = 1; id < 500; id++) {
  var c = desktopById(id);
  if (!c || c.type != "org.kde.plasma.private.systemtray") continue;
  c.currentConfigGroup = ["General"];
  c.writeConfig("hiddenItems", hide);
  c.reloadConfig();
  found++;
}
print(found ? "tray: " + hide.length + " items moved to the overflow" : "tray containment not found");
