/*
    PagerGlance — animated virtual desktop pager for Plasma 6
    Uses only public APIs (org.kde.taskmanager), so it keeps working
    after the private pager module changes in Plasma 6.6+.
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.kcmutils as KCMUtils

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool horizontalPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    readonly property bool anim: cfg.animationsEnabled
    readonly property int dur: anim ? cfg.animationDuration : 0
    readonly property color accent: cfg.useCustomAccent ? cfg.accentColor : Kirigami.Theme.highlightColor
    readonly property color fg: Kirigami.Theme.textColor

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    toolTipMainText: ""
    toolTipSubText: ""

    // ---------- data ----------
    TaskManager.VirtualDesktopInfo { id: vdInfo }
    TaskManager.ActivityInfo { id: activityInfo }

    readonly property int count: Math.max(1, vdInfo.numberOfDesktops)
    readonly property int currentIndex: {
        const ids = vdInfo.desktopIds;
        for (let i = 0; i < ids.length; ++i) {
            if (ids[i] == vdInfo.currentDesktop) return i;
        }
        return 0;
    }
    readonly property int rows: {
        let r = cfg.rowsMode === 0 ? vdInfo.desktopLayoutRows : cfg.customRows;
        return Math.max(1, Math.min(r || 1, count));
    }
    readonly property int columns: Math.ceil(count / rows)

    // Reference rectangle window geometry is mapped from
    readonly property rect refRect: {
        const c = Plasmoid.containment;
        if (cfg.onlyCurrentScreen && c && c.screenGeometry && c.screenGeometry.width > 0)
            return c.screenGeometry;
        const s = Qt.application.screens;
        if (!s || s.length === 0) return Qt.rect(0, 0, 1920, 1080);
        let x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9;
        for (let i = 0; i < s.length; ++i) {
            x1 = Math.min(x1, s[i].virtualX); y1 = Math.min(y1, s[i].virtualY);
            x2 = Math.max(x2, s[i].virtualX + s[i].width); y2 = Math.max(y2, s[i].virtualY + s[i].height);
        }
        return Qt.rect(x1, y1, x2 - x1, y2 - y1);
    }
    readonly property real aspect: refRect.height > 0 ? refRect.width / refRect.height : 16 / 9

    // ---------- wallpaper ----------
    property string wallpaperPath: ""
    readonly property int containmentId: Plasmoid.containment ? Plasmoid.containment.id : -1
    // This containment's own image first, otherwise the first one found. Only for the stock
    // image wallpaper; skip video/other plugins and missing files.
    readonly property string wallpaperCmd: "sh -c 'c=plasma-org.kde.plasma.desktop-appletsrc; f=\"$HOME/.config/$c\"; cid=" + containmentId + "; i=\"\"; p=\"\"; if [ \"$cid\" -ge 0 ]; then i=$(kreadconfig6 --file $c --group Containments --group $cid --group Wallpaper --group org.kde.image --group General --key Image 2>/dev/null); p=$(kreadconfig6 --file $c --group Containments --group $cid --key wallpaperplugin 2>/dev/null); fi; if [ -z \"$i\" ]; then p=$(grep -m1 \"^wallpaperplugin=\" \"$f\" | cut -d= -f2-); i=$(grep -m1 \"^Image=\" \"$f\" | cut -d= -f2-); fi; [ \"$p\" = org.kde.image ] || exit 0; i=${i#file://}; if [ -d \"$i\" ]; then i=$(ls -S \"$i\"/contents/images/* 2>/dev/null | head -n1); fi; [ -f \"$i\" ] && echo \"$i\"; exit 0'"
    readonly property string bgSource: {
        if (cfg.backgroundMode === 1 && wallpaperPath !== "")
            return wallpaperPath.startsWith("/") ? "file://" + wallpaperPath : wallpaperPath;
        if (cfg.backgroundMode === 2) return cfg.customImage;
        return "";
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            if (sourceName === root.wallpaperCmd)
                root.wallpaperPath = (data["stdout"] || "").trim();
            else if (sourceName === root.kwinEffectCmd) {
                const out = data["stdout"] || "";
                const fade = out.indexOf("fadedesktop=1") !== -1;
                const slide = out.indexOf("slide=1") !== -1;
                const v = fade ? 1 : slide ? 0 : 2;
                if (v !== root.kwinSwitch)
                    console.log("PagerGlance: KWin switch effect =", ["slide", "fade", "none"][v]);
                root.kwinSwitch = v;
            }
            disconnectSource(sourceName);
        }
        function run(cmd) { connectSource(cmd); }
    }
    Timer {
        running: cfg.backgroundMode === 1
        repeat: true
        interval: 30000
        triggeredOnStart: true
        onTriggered: exec.run(root.wallpaperCmd)
    }

    // ---------- follow KWin desktop-switch animation ----------
    // kwinSwitch: 0 slide, 1 fade, 2 none
    property int kwinSwitch: -1
    readonly property string kwinEffectCmd: "sh -c 'for e in fadedesktop kwin4_effect_fadedesktop slide; do if dbus-send --session --print-reply --dest=org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded string:$e 2>/dev/null | grep -q \"boolean true\"; then echo $e=1; else echo $e=0; fi; done'"
    // effective motion: 0 slide, 1 fade, 2 instant
    readonly property int motion: cfg.highlightMotion === 0 ? Math.max(0, kwinSwitch) : cfg.highlightMotion - 1
    Timer {
        running: cfg.highlightMotion === 0
        repeat: true
        interval: 60000
        triggeredOnStart: true
        onTriggered: exec.run(root.kwinEffectCmd)
    }

    // ---------- helpers ----------
    function a(c, al) { return Qt.rgba(c.r, c.g, c.b, al); }

    function desktopName(i) {
        const n = vdInfo.desktopNames[i];
        return n ? n : i18n("Desktop %1", i + 1);
    }
    // labelMode: 0 number, 1 name. Labels style always shows something.
    function labelFor(i) {
        if (!cfg.showLabels && cfg.style !== 2) return "";
        return cfg.labelMode === 1 ? desktopName(i) : String(i + 1);
    }

    function switchTo(i) {
        if (i < 0 || i >= count) return;
        if (i === currentIndex) {
            runAction(cfg.clickCurrentAction);
        } else {
            root.activateDesktop(i);
        }
    }

    function step(delta) {
        let wrap = cfg.wheelWrap === 0 ? vdInfo.navigationWrappingAround : cfg.wheelWrap === 1;
        let n = currentIndex + delta;
        if (n < 0) n = wrap ? count - 1 : 0;
        else if (n >= count) n = wrap ? 0 : count - 1;
        if (n !== currentIndex) root.activateDesktop(n);
    }

    // ---- desktop control via KWin D-Bus (works on all Plasma 6 versions) ----
    readonly property string vdmCall: "dbus-send --session --type=method_call --dest=org.kde.KWin /VirtualDesktopManager "

    function activateDesktop(i) {
        if (i < 0 || i >= count) return;
        const id = vdInfo.desktopIds[i];
        if (typeof id === "string" && id.length > 0) {
            exec.run(vdmCall + "org.freedesktop.DBus.Properties.Set string:org.kde.KWin.VirtualDesktopManager string:current variant:string:" + id);
        } else {
            exec.run("dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.setCurrentDesktop int32:" + (i + 1));
        }
    }
    function shQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function addDesktop() {
        const n = vdInfo.numberOfDesktops;
        exec.run(vdmCall + "org.kde.KWin.VirtualDesktopManager.createDesktop uint32:" + n + " string:" + shQuote(i18n("Desktop %1", n + 1)));
    }
    function removeLastDesktop() {
        if (vdInfo.numberOfDesktops <= 1) return;
        const id = vdInfo.desktopIds[vdInfo.numberOfDesktops - 1];
        exec.run(vdmCall + "org.kde.KWin.VirtualDesktopManager.removeDesktop string:" + shQuote(id));
    }

    // 0 nothing, 1 Overview, 2 Grid, 3 Present windows, 4 Show desktop
    function runAction(act) {
        const names = ["", "Overview", "Grid View", "ExposeAll", "Show Desktop"];
        const n = names[act] || "";
        if (n === "") return;
        exec.run("dbus-send --session --type=method_call --dest=org.kde.kglobalaccel /component/kwin "
                 + "org.kde.kglobalaccel.Component.invokeShortcut string:'" + n + "'");
    }

    function windowList(tasks, cnt) {
        let out = [];
        for (let r = 0; r < cnt; ++r) {
            const t = tasks.data(tasks.makeModelIndex(r), Qt.DisplayRole);
            if (t) out.push("• " + t);
        }
        if (out.length === 0) return i18n("No windows");
        return i18np("%1 window:", "%1 windows:", out.length) + "\n" + out.join("\n");
    }

    // Compute cell rectangles for the current style/size
    function computeLayout(W, H, fm) {
        const n = count + (cfg.showAddButton ? 1 : 0);
        const sp = cfg.spacing;
        let cells = [];
        let tw = 0, th = 0;

        if (cfg.style === 0) {
            // ---- Cards grid ----
            const gw = verticalPanel ? rows : columns;
            const gh = verticalPanel ? columns : rows;
            let cw, ch;
            if (horizontalPanel) {
                ch = (H - (gh - 1) * sp) / gh; cw = ch * aspect;
            } else if (verticalPanel) {
                cw = (W - (gw - 1) * sp) / gw; ch = cw / aspect;
            } else {
                cw = Math.min((W - (gw - 1) * sp) / gw, ((H - (gh - 1) * sp) / gh) * aspect);
                ch = cw / aspect;
            }
            cw = Math.max(4, Math.floor(cw)); ch = Math.max(4, Math.floor(ch));
            for (let i = 0; i < count; ++i) {
                const lr = Math.floor(i / columns), lc = i % columns;
                const cx = verticalPanel ? lr : lc, cy = verticalPanel ? lc : lr;
                cells.push({ x: cx * (cw + sp), y: cy * (ch + sp), w: cw, h: ch });
            }
            tw = gw * cw + (gw - 1) * sp;
            th = gh * ch + (gh - 1) * sp;
            if (cfg.showAddButton) {
                // add button as a square after the grid
                const s = Math.min(cw, ch);
                if (verticalPanel) {
                    cells.push({ x: (tw - s) / 2, y: th + sp, w: s, h: s }); th += sp + s;
                } else {
                    cells.push({ x: tw + sp, y: (th - s) / 2, w: s, h: s }); tw += sp + s;
                }
            }
        } else {
            // ---- Linear: dots / labels ----
            const thick = horizontalPanel ? H : verticalPanel ? W : Math.min(H, Kirigami.Units.gridUnit * 2);
            let pos = 0;
            for (let i = 0; i < n; ++i) {
                let len, cross;
                if (cfg.style === 1) {
                    cross = Math.max(4, Math.round(thick * cfg.dotSize / 100));
                    len = (i === currentIndex && i < count) ? Math.round(cross * cfg.dotStretch) : cross;
                } else {
                    cross = Math.max(10, Math.round(thick * 0.72));
                    const txt = i < count ? labelFor(i) : "+";
                    len = verticalPanel ? cross : Math.max(cross, Math.ceil(fm.advanceWidth(txt)) + Math.round(cross * 0.8));
                    if (verticalPanel) cross = Math.max(10, Math.round(thick * 0.72));
                }
                const off = Math.round((thick - cross) / 2);
                if (verticalPanel) cells.push({ x: off, y: pos, w: cross, h: len });
                else cells.push({ x: pos, y: off, w: len, h: cross });
                pos += len + sp;
            }
            pos -= sp;
            tw = verticalPanel ? thick : pos;
            th = verticalPanel ? pos : thick;
        }
        return { cells: cells, w: Math.max(1, tw), h: Math.max(1, th) };
    }

    // ---------- context menu ----------
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Add Virtual Desktop")
            icon.name: "list-add"
            onTriggered: root.addDesktop()
        },
        PlasmaCore.Action {
            text: i18n("Remove Last Virtual Desktop")
            icon.name: "list-remove"
            enabled: vdInfo.numberOfDesktops > 1
            onTriggered: root.removeLastDesktop()
        },
        PlasmaCore.Action {
            text: i18n("Open Overview")
            icon.name: "view-grid"
            onTriggered: root.runAction(1)
        },
        PlasmaCore.Action {
            text: i18n("Configure Virtual Desktops…")
            icon.name: "configure"
            onTriggered: KCMUtils.KCMLauncher.openSystemSettings("kcm_kwin_virtualdesktops")
        }
    ]

    // ======================================================================
    fullRepresentation: Item {
        id: view

        FontMetrics { id: fm; font: Kirigami.Theme.defaultFont }

        readonly property var lay: root.computeLayout(width, height, fm)

        Layout.minimumWidth: root.horizontalPanel ? lay.w : -1
        Layout.preferredWidth: root.horizontalPanel ? lay.w : (root.verticalPanel ? -1 : Kirigami.Units.gridUnit * 18)
        Layout.maximumWidth: root.horizontalPanel ? lay.w : -1
        Layout.minimumHeight: root.verticalPanel ? lay.h : -1
        Layout.preferredHeight: root.verticalPanel ? lay.h : (root.horizontalPanel ? -1 : Kirigami.Units.gridUnit * 6)
        Layout.maximumHeight: root.verticalPanel ? lay.h : -1

        // drag state
        property bool dragActive: false
        property int dropIndex: -1
        property var dragIcon: ""
        property int dragSourceIndex: -1
        property int dragWinRow: -1
        // briefly freeze window outlines after a click so nothing jumps around
        property bool clickQuiet: false
        Timer { id: quietTimer; interval: 800; onTriggered: view.clickQuiet = false }
        function quiet() { clickQuiet = true; quietTimer.restart(); }

        function indexAt(px, py) {
            for (let i = 0; i < root.count; ++i) {
                const c = lay.cells[i];
                if (c && px >= c.x && px <= c.x + c.w && py >= c.y && py <= c.y + c.h) return i;
            }
            return -1;
        }

        // Mouse wheel switching
        WheelHandler {
            enabled: cfg.wheelEnabled
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property int acc: 0
            onWheel: (ev) => {
                acc += (ev.angleDelta.y !== 0 ? ev.angleDelta.y : ev.angleDelta.x);
                while (Math.abs(acc) >= 120) {
                    const dir = acc > 0 ? -1 : 1;
                    root.step(cfg.invertWheel ? -dir : dir);
                    acc += acc > 0 ? -120 : 120;
                }
            }
        }

        Item {
            id: content
            width: view.lay.w
            height: view.lay.h
            x: root.horizontalPanel ? 0 : Math.round((view.width - width) / 2)
            y: root.verticalPanel ? 0 : Math.round((view.height - height) / 2)

            // ------------- sliding highlight -------------
            Item {
                id: hl
                z: 0
                property real l: 0; property real r: 0; property real t: 0; property real b: 0
                property bool ready: false
                readonly property var tgt: view.lay.cells[root.currentIndex]
                onTgtChanged: move()
                Component.onCompleted: move()

                function move() {
                    if (!tgt) return;
                    const nl = tgt.x, nr = tgt.x + tgt.w, nt = tgt.y, nb = tgt.y + tgt.h;
                    if (!ready || !root.anim || root.motion === 2) {
                        anim.stop(); fadeAnim.stop(); hl.opacity = 1;
                        l = nl; r = nr; t = nt; b = nb; ready = true; return;
                    }
                    if (root.motion === 1) {
                        anim.stop();
                        pl = nl; pr = nr; pt = nt; pb = nb;
                        fadeAnim.restart();
                        return;
                    }
                    fadeAnim.stop(); hl.opacity = 1;
                    const d = root.dur;
                    const liquid = cfg.animationStyle === 1;
                    const fast = liquid ? Math.round(d * 0.5) : d;
                    const fx = nl > l, fy = nt > t;
                    const ez = cfg.animationStyle === 2 ? Easing.OutBack : Easing.OutCubic;
                    aL.to = nl; aR.to = nr; aT.to = nt; aB.to = nb;
                    aL.duration = fx ? d : fast;  aR.duration = fx ? fast : d;
                    aT.duration = fy ? d : fast;  aB.duration = fy ? fast : d;
                    aL.easing.type = ez; aR.easing.type = ez; aT.easing.type = ez; aB.easing.type = ez;
                    anim.restart();
                }

                // pending target for fade mode
                property real pl: 0; property real pr: 0; property real pt: 0; property real pb: 0
                SequentialAnimation {
                    id: fadeAnim
                    NumberAnimation { target: hl; property: "opacity"; to: 0; duration: Math.round(root.dur * 0.45); easing.type: Easing.InQuad }
                    ScriptAction { script: { hl.l = hl.pl; hl.r = hl.pr; hl.t = hl.pt; hl.b = hl.pb; } }
                    NumberAnimation { target: hl; property: "opacity"; to: 1; duration: Math.round(root.dur * 0.55); easing.type: Easing.OutQuad }
                }

                ParallelAnimation {
                    id: anim
                    NumberAnimation { id: aL; target: hl; property: "l" }
                    NumberAnimation { id: aR; target: hl; property: "r" }
                    NumberAnimation { id: aT; target: hl; property: "t" }
                    NumberAnimation { id: aB; target: hl; property: "b" }
                }

                readonly property int mode: cfg.style === 1 ? 0 : cfg.activeStyle
                readonly property int barH: Math.max(2, Math.round(Kirigami.Units.smallSpacing * 0.75))

                Rectangle {
                    id: hlRect
                    x: Math.round(hl.l)
                    width: Math.max(0, Math.round(hl.r) - Math.round(hl.l))
                    y: Math.round(hl.mode === 2 ? hl.b - hl.barH : hl.t)
                    height: hl.mode === 2 ? hl.barH : Math.max(0, Math.round(hl.b) - Math.round(hl.t))
                    radius: hl.mode === 2 ? hl.barH / 2
                          : cfg.style === 1 ? Math.min(width, height) / 2
                          : cfg.style === 2 ? Math.min(height / 2, cfg.cornerRadius + 2)
                          : cfg.cornerRadius
                    color: hl.mode === 1 ? "transparent"
                         : hl.mode === 2 ? root.accent
                         : cfg.style === 0 ? root.a(root.accent, 0.38) : root.accent
                    border.width: (cfg.style === 0) ? 0 : (hl.mode === 1 ? 2 : 0)
                    antialiasing: radius > 0
                    border.color: root.accent
                    layer.enabled: cfg.glow
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.accent
                        shadowBlur: 0.7
                        shadowOpacity: 0.85
                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                        blurMax: 12
                    }
                }
            }

            // border of the active desktop, drawn above the windows (cards only)
            Rectangle {
                z: 5
                visible: cfg.style === 0 && hl.mode !== 2
                opacity: hl.opacity
                x: hlRect.x; y: hlRect.y; width: hlRect.width; height: hlRect.height
                radius: hlRect.radius
                color: "transparent"
                border.width: hl.mode === 1 ? 2 : 1
                border.color: root.accent
            }

            // ------------- desktops -------------
            Repeater {
                model: root.count
                delegate: Item {
                    id: cell
                    required property int index
                    readonly property var geo: view.lay.cells[index] || ({ x: 0, y: 0, w: 0, h: 0 })
                    readonly property bool isCurrent: index === root.currentIndex
                    readonly property var desktopId: vdInfo.desktopIds[index]
                    readonly property bool hovered: hover.hovered
                    readonly property bool isDropTarget: view.dragActive && view.dropIndex === index && view.dragSourceIndex !== index
                    z: 1

                    x: geo.x; y: geo.y; width: geo.w; height: geo.h
                    Behavior on x { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                    Behavior on width { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                    Behavior on height { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }

                    // fade/scale in when created
                    opacity: 0
                    Component.onCompleted: appear.start()
                    NumberAnimation { id: appear; target: cell; property: "opacity"; from: 0; to: 1; duration: root.anim ? root.dur : 0 }

                    TaskManager.TasksModel {
                        id: tasks
                        groupMode: TaskManager.TasksModel.GroupDisabled
                        sortMode: TaskManager.TasksModel.SortDisabled
                        filterByVirtualDesktop: true
                        virtualDesktop: cell.desktopId
                        filterByActivity: true
                        activity: activityInfo.currentActivity
                        filterByScreen: cfg.onlyCurrentScreen
                        screenGeometry: root.refRect
                    }

                    HoverHandler { id: hover }

                    PlasmaCore.ToolTipArea {
                        anchors.fill: parent
                        active: cfg.showTooltip && !view.dragActive
                        mainText: root.desktopName(cell.index)
                        subText: root.windowList(tasks, tasks.count)
                        textFormat: Text.PlainText
                        location: Plasmoid.location

                        Item {
                            id: body
                            anchors.fill: parent
                            scale: (cfg.hoverZoom && cell.hovered && !view.dragActive) ? 1.07 : (cell.isDropTarget ? 1.1 : 1.0)
                            Behavior on scale { enabled: root.anim; NumberAnimation { duration: Math.round(root.dur * 0.6); easing.type: Easing.OutCubic } }

                            // ===== Dots style =====
                            Rectangle {
                                visible: cfg.style === 1
                                anchors.fill: parent
                                radius: Math.min(width, height) / 2
                                color: cell.isCurrent ? "transparent"
                                     : root.a(root.fg, cell.isDropTarget ? 0.7 : (tasks.count > 0 ? 0.55 : 0.22) + (cell.hovered ? 0.2 : 0))
                                Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }
                            }

                            // ===== Labels style =====
                            Rectangle {
                                visible: cfg.style === 2
                                anchors.fill: parent
                                radius: Math.min(height / 2, cfg.cornerRadius + 2)
                                color: root.a(root.fg, cfg.bgOpacity / 100 + (cell.hovered ? 0.08 : 0))
                                border.width: cell.isDropTarget ? 2 : 0
                                border.color: root.accent
                                Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }

                                PlasmaComponents3.Label {
                                    anchors.centerIn: parent
                                    width: parent.width - 4
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: root.labelFor(cell.index)
                                    font.bold: cell.isCurrent
                                    font.pixelSize: Math.max(8, Math.round(parent.height * 0.5))
                                    color: (cell.isCurrent && hl.mode === 0) ? Kirigami.Theme.highlightedTextColor
                                         : cell.isCurrent ? root.accent : root.fg
                                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }
                                }
                                // occupied marker
                                Rectangle {
                                    visible: tasks.count > 0 && !cell.isCurrent
                                    width: 4; height: 4; radius: 2
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 1
                                    color: root.a(root.fg, 0.7)
                                }
                            }

                            // ===== Cards style =====
                            Item {
                                id: card
                                visible: cfg.style === 0
                                anchors.fill: parent

                                Rectangle {
                                    id: cardBg
                                    anchors.fill: parent
                                    radius: cfg.cornerRadius
                                    color: root.a(root.fg, cfg.bgOpacity / 100 + (cell.hovered ? 0.06 : 0))
                                    border.width: cell.isDropTarget ? 2 : 1
                                    border.color: cell.isDropTarget ? root.accent : root.a(root.fg, 0.12)
                                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }
                                }

                                // background image (wallpaper / custom), rounded
                                Item {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    visible: root.bgSource !== ""
                                    layer.enabled: visible
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: imgMask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1.0
                                    }
                                    Image {
                                        anchors.fill: parent
                                        source: root.bgSource
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize.width: 512
                                        asynchronous: true
                                        cache: true
                                        opacity: (cfg.imageOpacity / 100) * ((cfg.dimInactive && !cell.isCurrent && !cell.hovered) ? 0.55 : 1.0)
                                        Behavior on opacity { enabled: root.anim; NumberAnimation { duration: root.dur } }
                                    }
                                }
                                Rectangle {
                                    id: imgMask
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: Math.max(0, cfg.cornerRadius - 1)
                                    visible: false
                                    layer.enabled: true
                                }

                                // windows
                                Item {
                                    id: winLayer
                                    anchors.fill: parent
                                    anchors.margins: 0
                                    clip: true
                                    visible: cfg.showWindows

                                    Repeater {
                                        model: winLayer.visible ? tasks : null
                                        delegate: Rectangle {
                                            id: win
                                            required property var model
                                            required property int index
                                            // last real geometry: Plasma briefly reports an empty one when a window is activated
                                            property rect lastG: Qt.rect(0, 0, 0, 0)
                                            readonly property var rawG: model.Geometry
                                            onRawGChanged: if (rawG && rawG.width > 0 && rawG.height > 0) lastG = rawG
                                            Component.onCompleted: { if (rawG && rawG.width > 0) lastG = rawG; Qt.callLater(() => settled = true); }
                                            readonly property rect g: lastG
                                            property bool settled: false
                                            readonly property bool animGeo: root.anim && cfg.animateWindows && settled && !view.clickQuiet
                                            readonly property real sx: winLayer.width / Math.max(1, root.refRect.width)
                                            readonly property real sy: winLayer.height / Math.max(1, root.refRect.height)
                                            visible: model.IsMinimized !== true && g.width > 0
                                            z: model.StackingOrder !== undefined ? model.StackingOrder : index
                                            x: Math.round((g.x - root.refRect.x) * sx)
                                            y: Math.round((g.y - root.refRect.y) * sy)
                                            width: Math.max(3, Math.round(g.width * sx))
                                            height: Math.max(3, Math.round(g.height * sy))
                                            Behavior on x { enabled: win.animGeo; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                                            Behavior on y { enabled: win.animGeo; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                                            Behavior on width { enabled: win.animGeo; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                                            Behavior on height { enabled: win.animGeo; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }

                                            readonly property bool isWindow: true
                                            radius: 0
                                            opacity: (view.dragActive && view.dragSourceIndex === cell.index && view.dragWinRow === index) ? 0.3 : 1
                                            antialiasing: false
                                            color: (model.IsActive && cell.isCurrent) ? root.a(root.fg, 0.28)
                                                 : root.a(root.fg, 0.12)
                                            border.width: 1
                                            border.color: (model.IsActive && cell.isCurrent) ? root.accent : root.a(root.fg, 0.55)
                                            Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }

                                            Item {
                                                id: iconBox
                                                readonly property real avail: Math.min(parent.width, parent.height) * cfg.iconScale / 100
                                                anchors.centerIn: parent
                                                width: Math.max(6, Math.min(48, Math.round(avail)))
                                                height: width
                                                visible: cfg.showIcons && avail >= 5

                                                // window's own icon
                                                Kirigami.Icon {
                                                    id: winIcon
                                                    anchors.fill: parent
                                                    roundToIconSize: false
                                                    source: win.model.decoration
                                                }
                                                // backup: icon from the app id, then a generic one
                                                Kirigami.Icon {
                                                    anchors.fill: parent
                                                    roundToIconSize: false
                                                    visible: !winIcon.valid
                                                    source: win.model.AppId || ""
                                                    fallback: "application-x-executable"
                                                }
                                            }
                                        }
                                    }
                                }

                                // label
                                PlasmaComponents3.Label {
                                    visible: text !== "" && card.height >= 12
                                    text: root.labelFor(cell.index)
                                    z: 100
                                    x: cfg.labelPosition === 0 ? Math.round((parent.width - width) / 2) : Math.max(3, cfg.cornerRadius / 2)
                                    y: cfg.labelPosition === 0 ? Math.round((parent.height - height) / 2) : 1
                                    width: Math.min(implicitWidth, parent.width - 6)
                                    elide: Text.ElideRight
                                    font.bold: cell.isCurrent
                                    font.pixelSize: cfg.labelPosition === 0
                                        ? Math.max(8, Math.round(parent.height * 0.42))
                                        : Math.max(7, Math.round(parent.height * 0.28))
                                    color: cell.isCurrent ? root.accent : root.fg
                                    opacity: (cfg.labelPosition === 0 && tasks.count > 0 && cfg.showWindows) ? 0.85 : 1
                                    style: Text.Outline
                                    styleColor: root.a(Kirigami.Theme.backgroundColor, 0.6)
                                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }
                                }

                                // window count badge
                                Rectangle {
                                    visible: cfg.showWindowCount && tasks.count > 0 && card.height >= 16
                                    z: 101
                                    height: Math.max(10, Math.round(card.height * 0.32))
                                    width: Math.max(height, badgeText.implicitWidth + 4)
                                    radius: height / 2
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 1
                                    color: root.accent
                                    PlasmaComponents3.Label {
                                        id: badgeText
                                        anchors.centerIn: parent
                                        text: tasks.count
                                        font.pixelSize: Math.max(7, Math.round(parent.height * 0.7))
                                        font.bold: true
                                        color: Kirigami.Theme.highlightedTextColor
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: cellMa
                            anchors.fill: parent
                            z: 1000
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            preventStealing: true
                            cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            Accessible.role: Accessible.Button
                            Accessible.name: root.desktopName(cell.index)
                            property point pressPt
                            property real pressTime: 0
                            property var hitWin: null
                            property bool dragging: false
                            property bool moved: false

                            function findWin(mx, my) {
                                if (cfg.style !== 0 || !cfg.showWindows || !winLayer.visible) return null;
                                const p = mapToItem(winLayer, mx, my);
                                let best = null;
                                const kids = winLayer.children;
                                for (let i = 0; i < kids.length; ++i) {
                                    const k = kids[i];
                                    if (!k.isWindow || !k.visible) continue;
                                    if (p.x >= k.x && p.x <= k.x + k.width && p.y >= k.y && p.y <= k.y + k.height) {
                                        if (!best || k.z >= best.z) best = k;
                                    }
                                }
                                return best;
                            }
                            function resetDrag() {
                                dragging = false;
                                view.dragActive = false; view.dropIndex = -1;
                                view.dragSourceIndex = -1; view.dragWinRow = -1;
                            }

                            onPressed: (m) => {
                                pressPt = Qt.point(m.x, m.y);
                                pressTime = Date.now();
                                dragging = false; moved = false;
                                hitWin = m.button === Qt.LeftButton ? findWin(m.x, m.y) : null;
                            }
                            onPositionChanged: (m) => {
                                if (!cfg.dragWindows || !hitWin) return;
                                if (!dragging && Math.hypot(m.x - pressPt.x, m.y - pressPt.y) > Math.max(12, Qt.styleHints.startDragDistance)
                            && (Date.now() - pressTime) > 150) {
                                    dragging = true; moved = true;
                                    view.dragIcon = hitWin.model.decoration;
                                    view.dragSourceIndex = cell.index;
                                    view.dragWinRow = hitWin.index;
                                    ghost.width = Math.max(14, hitWin.width);
                                    ghost.height = Math.max(10, hitWin.height);
                                    view.dragActive = true;
                                }
                                if (dragging) {
                                    const p = mapToItem(content, m.x, m.y);
                                    ghost.x = p.x - ghost.width / 2;
                                    ghost.y = p.y - ghost.height / 2;
                                    view.dropIndex = view.indexAt(p.x, p.y);
                                }
                            }
                            onReleased: (m) => {
                                if (!dragging) return;
                                const p = mapToItem(content, m.x, m.y);
                                const t = view.indexAt(p.x, p.y);
                                if (t >= 0 && t !== cell.index && hitWin)
                                    tasks.requestVirtualDesktops(tasks.makeModelIndex(hitWin.index), [vdInfo.desktopIds[t]]);
                                resetDrag();
                            }
                            onCanceled: resetDrag()
                            onClicked: (m) => {
                                if (m.button === Qt.MiddleButton) { root.runAction(cfg.middleClickAction); return; }
                                if (moved) return;
                                view.quiet();
                                if (hitWin && cfg.windowClickActivates)
                                    tasks.requestActivate(tasks.makeModelIndex(hitWin.index));
                                else
                                    root.switchTo(cell.index);
                            }
                        }
                    }
                }
            }

            // ------------- add desktop button -------------
            Item {
                id: addBtn
                visible: cfg.showAddButton && view.lay.cells.length > root.count
                readonly property var geo: view.lay.cells[root.count] || ({ x: 0, y: 0, w: 0, h: 0 })
                x: geo.x; y: geo.y; width: geo.w; height: geo.h
                z: 1
                Behavior on x { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: root.anim; NumberAnimation { duration: root.dur; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: cfg.style === 1 ? Math.min(width, height) / 2 : Math.min(height / 2, cfg.cornerRadius)
                    color: root.a(root.fg, addHover.hovered ? 0.22 : cfg.bgOpacity / 100)
                    scale: addHover.hovered && cfg.hoverZoom ? 1.1 : 1
                    Behavior on scale { enabled: root.anim; NumberAnimation { duration: Math.round(root.dur * 0.6) } }
                    Behavior on color { enabled: root.anim; ColorAnimation { duration: root.dur } }
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Math.round(Math.min(parent.width, parent.height) * 0.7)
                        height: width
                        source: "list-add"
                        visible: width >= 6
                    }
                }
                HoverHandler { id: addHover }
                PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: i18n("Add virtual desktop") }
                MouseArea {
                    anchors.fill: parent
                    z: 1000
                    onClicked: root.addDesktop()
                }
            }

            // ------------- drag ghost -------------
            Rectangle {
                id: ghost
                z: 1000
                visible: view.dragActive
                radius: 3
                color: root.a(root.accent, 0.45)
                border.color: root.accent
                border.width: 1
                scale: view.dragActive ? 1.15 : 0.6
                Behavior on scale { enabled: root.anim; NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Math.round(Math.min(parent.width, parent.height) * 0.7)
                    height: width
                    source: view.dragIcon
                }
            }
        }
    }
}
