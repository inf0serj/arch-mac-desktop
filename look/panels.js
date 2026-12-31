// Menu bar at the top and a dock at the bottom. Old panels are removed last.
var old = panels();

var bar = new Panel;
bar.location = "top";
bar.height = 30;
bar.lengthMode = "fill";
bar.floating = false;
bar.hiding = "none";
["org.kde.plasma.kickoff", "org.kde.plasma.appmenu", "org.kde.plasma.panelspacer",
 "org.kde.plasma.systemtray", "org.kde.plasma.digitalclock"].forEach(function (t) { bar.addWidget(t); });
bar.widgets("org.kde.plasma.digitalclock").forEach(function (w) {
    w.currentConfigGroup = ["Appearance"];
    w.writeConfig("showDate", true);
    w.writeConfig("dateDisplayFormat", 1); // beside the time
    w.writeConfig("dateFormat", "custom");
    w.writeConfig("customDateFormat", "ddd MMM d");
});

var dock = new Panel;
dock.location = "bottom";
dock.height = 60;
dock.alignment = "center";
dock.lengthMode = "fit";
dock.floating = true;
dock.hiding = "dodgewindows";
var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", LAUNCHERS);
tasks.writeConfig("showOnlyCurrentDesktop", false);
dock.addWidget("org.kde.plasma.trash");

if (bar.widgets().length === 5 && dock.widgets().length === 2) {
    old.forEach(function (p) { p.remove(); });
    print("ok");
} else {
    bar.remove(); dock.remove();
    print("failed, old panels kept");
}
