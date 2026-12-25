import os
modes = {
 "Dark": dict(win="#0c0e16", view="#10131d", alt="#151926", btn="#1a1f2e", btnalt="#202638", header="#0c0e16",
   fg="#e8ecf5", fg2="#c9cfdc", muted="#8b92a8", accent="#00e5ff", onacc="#0a0a0f",
   link="#00e5ff", visited="#ff2e88", neg="#ff2e88", neu="#ffb547", pos="#39ff88", hover="#00e5ff",
   tip="#151926", effects=True),
 "Color": dict(win="#f4f8fc", view="#ffffff", alt="#eef3f9", btn="#e8f0f8", btnalt="#dde8f3", header="#ffffff",
   fg="#1d2b3a", fg2="#34485c", muted="#5b6f86", accent="#2a85c6", onacc="#ffffff",
   link="#2a85c6", visited="#e0588f", neg="#c8326f", neu="#b8740f", pos="#1f8a5b", hover="#e0588f",
   tip="#ffffff", effects=True),
 "White": dict(win="#ffffff", view="#ffffff", alt="#ffffff", btn="#ffffff", btnalt="#ffffff", header="#ffffff",
   fg="#000000", fg2="#000000", muted="#000000", accent="#000000", onacc="#ffffff",
   link="#000000", visited="#000000", neg="#000000", neu="#000000", pos="#000000", hover="#000000",
   tip="#ffffff", effects=False),
}
def rgb(h): return ",".join(str(int(h[i:i+2],16)) for i in (1,3,5))
def group(bg, bgalt, fg, inactive, m, focus=None):
    return {"BackgroundNormal":bg,"BackgroundAlternate":bgalt,"ForegroundNormal":fg,"ForegroundInactive":inactive,
            "ForegroundActive":m["accent"] if fg!=m["onacc"] else fg,"ForegroundLink":m["link"],"ForegroundVisited":m["visited"],
            "ForegroundNegative":m["neg"],"ForegroundNeutral":m["neu"],"ForegroundPositive":m["pos"],
            "DecorationFocus":focus or m["accent"],"DecorationHover":m["hover"]}
for name,m in modes.items():
    sel = group(m["accent"], m["accent"], m["onacc"], m["onacc"], m, focus=m["accent"])
    sel.update(ForegroundLink=m["onacc"], ForegroundVisited=m["onacc"], ForegroundActive=m["onacc"])
    if name == "White":   # everything stays pure black or white: no colored status text on the inverted selection
        sel.update(ForegroundNegative="#ffffff", ForegroundNeutral="#ffffff", ForegroundPositive="#ffffff")
    groups = {
      "Colors:Window": group(m["win"], m["alt"], m["fg"], m["muted"], m),
      "Colors:View": group(m["view"], m["alt"], m["fg"], m["muted"], m),
      "Colors:Button": group(m["btn"], m["btnalt"], m["fg"], m["muted"], m),
      "Colors:Selection": sel,
      "Colors:Tooltip": group(m["tip"], m["alt"], m["fg"], m["muted"], m),
      "Colors:Complementary": group(modes["Dark"]["win"] if name!="White" else "#000000", modes["Dark"]["alt"] if name!="White" else "#000000",
                                    "#e8ecf5" if name!="White" else "#ffffff", "#8b92a8" if name!="White" else "#ffffff", modes["Dark"] if name!="White" else dict(m, accent="#ffffff", link="#ffffff", visited="#ffffff", neg="#ffffff", neu="#ffffff", pos="#ffffff", hover="#ffffff")),
      "Colors:Header": group(m["header"], m["alt"], m["fg"], m["muted"], m),
      "Colors:Header][Inactive": group(m["header"], m["alt"], m["fg"], m["muted"], m),
    }
    out = [f"# nullos {name} mode (formerly Focus / Fun / Whiteout), colors from the approved desktop handoff (Dec 2026)", ""]
    for state in ("Disabled","Inactive"):
        out.append(f"[ColorEffects:{state}]")
        if not m["effects"]:
            out += ["Enable=false", "ChangeSelectionColor=false", ""]   # White: no grey for disabled or inactive
        elif state=="Disabled":
            out += ["Color=56,56,56","ColorAmount=0","ColorEffect=0","ContrastAmount=0.65","ContrastEffect=1","IntensityAmount=0.1","IntensityEffect=2",""]
        else:
            out += ["ChangeSelectionColor=true","Color=112,111,110","ColorAmount=0.025","ColorEffect=2","ContrastAmount=0.1","ContrastEffect=2","Enable=false","IntensityAmount=0","IntensityEffect=0",""]
    for g,keys in groups.items():
        out.append(f"[{g}]")
        out += [f"{k}={rgb(v)}" for k,v in sorted(keys.items())]
        out.append("")
    out += ["[General]", f"ColorScheme=Null{name}", f"Name=Null {name}", "shadeSortColumn=true", "",
            "[KDE]", "contrast=4", "",
            "[WM]", f"activeBackground={rgb(m['header'])}", f"activeBlend={rgb(m['fg'])}", f"activeForeground={rgb(m['fg'])}",
            f"inactiveBackground={rgb(m['header'])}", f"inactiveBlend={rgb(m['muted'])}", f"inactiveForeground={rgb(m['muted'])}", ""]
    open(f"color-schemes/Null{name}.colors","w").write("\n".join(out))

term = {
 "Dark": dict(bg="#0c0e16", fg="#e8ecf5", c=["#0c0e16","#ff2e88","#39ff88","#ffb547","#4d7cff","#c77dff","#00e5ff","#c9cfdc"],
               ci=["#8b92a8","#ff5ca3","#6dffa6","#ffc970","#7a9dff","#d9a3ff","#5cefff","#ffffff"]),
 "Color": dict(bg="#ffffff", fg="#1d2b3a", c=["#1d2b3a","#c8326f","#1f8a5b","#b8740f","#2a85c6","#8a4fc2","#1c8fa3","#5b6f86"],
             ci=["#34485c","#e0588f","#27a56e","#d18a1c","#4a9fdb","#a46ad8","#26a9bf","#1d2b3a"]),
 "White": dict(bg="#ffffff", fg="#000000", c=["#000000"]*8, ci=["#000000"]*8),
}
for name,t in term.items():
    # see-through terminal with the wallpaper showing clearly behind it, like Kali (no blur,
    # which only smeared it into a dark haze); White stays solid
    op = {"Dark": "0.55", "Color": "0.65"}.get(name, "1")
    blur = "false"
    L=[f"# nullos {name} mode terminal colors", "[General]", f"Description=Null {name}", f"Opacity={op}", f"Blur={blur}", "Wallpaper=", "",
       "[Background]", f"Color={rgb(t['bg'])}", "", "[BackgroundIntense]", f"Color={rgb(t['bg'])}", "", "[BackgroundFaint]", f"Color={rgb(t['bg'])}", "",
       "[Foreground]", f"Color={rgb(t['fg'])}", "", "[ForegroundIntense]", f"Color={rgb(t['fg'])}", "Bold=true", "", "[ForegroundFaint]", f"Color={rgb(t['fg'])}", ""]
    for i in range(8):
        L += [f"[Color{i}]", f"Color={rgb(t['c'][i])}", "", f"[Color{i}Intense]", f"Color={rgb(t['ci'][i])}", "", f"[Color{i}Faint]", f"Color={rgb(t['c'][i])}", ""]
    open(f"konsole/Null{name}.colorscheme","w").write("\n".join(L))
    open(f"konsole/Null {name}.profile","w").write("\n".join([
      "[Appearance]", f"ColorScheme=Null{name}", "Font=JetBrains Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1", "",
      "[General]", "Command=/bin/zsh", f"Name=Null {name}", "Parent=FALLBACK/", "",
      "[Scrolling]", "HistorySize=10000", "ScrollBarPosition=2", ""]))   # 2 = no scrollbar, like Kali
