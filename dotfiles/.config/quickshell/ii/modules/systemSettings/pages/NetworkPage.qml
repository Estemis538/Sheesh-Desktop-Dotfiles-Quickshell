import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property bool wifiOn: false
    property bool scanning: false
    property var nets: []
    property var saved: []
    property var devs: []
    property var details: ({})
    property string connecting: ""

    // nmcli -t output: fields split by ':' with '\:' escapes
    function split(l) {
        const out = []; let cur = "";
        for (let i = 0; i < l.length; i++) {
            if (l[i] === "\\" && i + 1 < l.length) { cur += l[++i]; continue; }
            if (l[i] === ":") { out.push(cur); cur = ""; continue; }
            cur += l[i];
        }
        out.push(cur);
        return out;
    }
    function lines(o) { return o.split("\n").filter(l => l.trim() !== "").map(l => page.split(l)); }
    function refresh(rescan) {
        Sh.run("nmcli radio wifi", o => page.wifiOn = o.trim() === "enabled");
        if (rescan) page.scanning = true;
        Sh.run(`nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list ${rescan ? "--rescan yes" : ""} 2>/dev/null`, o => {
            const best = {};
            page.lines(o).forEach(p => {
                if (!p[1]) return;
                const n = { active: p[0] === "*", ssid: p[1], signal: +p[2], secure: (p[3] ?? "") !== "" && p[3] !== "--" };
                if (!best[n.ssid] || n.active || (!best[n.ssid].active && n.signal > best[n.ssid].signal)) best[n.ssid] = n;
            });
            page.nets = Object.values(best).sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
            page.scanning = false;
        });
        Sh.run("nmcli -t -f NAME,TYPE,ACTIVE,DEVICE con show", o => page.saved = page.lines(o).map(p => ({ name: p[0], type: p[1], active: p[2] === "yes", dev: p[3] })));
        Sh.run("nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status", o => {
            page.devs = page.lines(o).filter(p => p[1] === "wifi" || p[1] === "ethernet").map(p => ({ dev: p[0], type: p[1], state: p[2], con: p[3] }));
            const active = page.devs.find(d => d.state === "connected");
            if (active) Sh.run(`nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR dev show ${Sh.q(active.dev)}`, o2 => {
                const d = { dev: active.dev, type: active.type, con: active.con };
                o2.split("\n").forEach(l => { const i = l.indexOf(":"); if (i > 0) { const k = l.slice(0, i).replace(/\[\d+\]/, ""); if (!d[k]) d[k] = l.slice(i + 1).replace(/\\:/g, ":"); } });
                page.details = d;
            }); else page.details = ({});
        });
    }
    Component.onCompleted: refresh(false)
    Timer { interval: 8000; running: true; repeat: true; onTriggered: page.refresh(false) }

    function connect(n) {
        const known = page.saved.some(s => s.name === n.ssid);
        const go = pw => {
            page.connecting = n.ssid;
            const cmd = known && pw === undefined ? ["nmcli", "con", "up", "id", n.ssid] : ["nmcli", "dev", "wifi", "connect", n.ssid].concat(pw ? ["password", pw] : []);
            Sh.run(cmd, (o, code) => {
                page.connecting = "";
                if (code !== 0) SysApp.toast("Не удалось подключиться к «" + n.ssid + "»");
                page.refresh(false);
            });
        };
        if (!known && n.secure) SysApp.prompt({ title: "Подключение к «" + n.ssid + "»", text: "Введите пароль сети", password: true, okText: "Подключить" }, pw => go(pw));
        else go(undefined);
    }

    SGroup {
        SRow {
            icon: page.details.type === "ethernet" ? "lan" : page.details.con ? "wifi" : "wifi_off"
            iconColor: page.details.con ? SysTheme.accent : SysTheme.fgDim
            title: page.details.con ? page.details.con : "Нет подключения"
            subtitle: page.details.con ? (page.details.type === "ethernet" ? "Ethernet" : "Wi‑Fi") + " · подключено к интернету" : "Выберите сеть ниже"
        }
        SRow {
            visible: !!page.details["IP4.ADDRESS"]
            title: "IP-адрес"
            subtitle: (page.details["IP4.ADDRESS"] ?? "") + " · шлюз " + (page.details["IP4.GATEWAY"] ?? "—") + " · DNS " + (page.details["IP4.DNS"] ?? "—")
            selectableText: true
            icon: "info"
        }
    }

    SHeader { text: "Wi‑Fi" }
    SGroup {
        SRow {
            icon: "wifi"
            title: "Wi‑Fi"
            subtitle: page.wifiOn ? (page.scanning ? "Поиск сетей…" : page.nets.length + " сетей рядом") : "Выключен"
            SButton { visible: page.wifiOn; icon: "refresh"; implicitWidth: 34; busy: page.scanning; onClicked: page.refresh(true) }
            SToggle { checked: page.wifiOn; onToggled: v => { page.wifiOn = v; Sh.run(["nmcli", "radio", "wifi", v ? "on" : "off"], () => page.refresh(v)); } }
        }
        Repeater {
            model: page.wifiOn ? page.nets.slice(0, 14) : []
            SRow {
                id: net
                required property var modelData
                icon: modelData.signal > 70 ? "signal_wifi_4_bar" : modelData.signal > 45 ? "network_wifi_3_bar" : modelData.signal > 20 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                iconColor: modelData.active ? SysTheme.accent : SysTheme.fgDim
                title: modelData.ssid
                subtitle: (modelData.active ? "Подключено · " : "") + (modelData.secure ? "Защищённая" : "Открытая") + (page.saved.some(s => s.name === modelData.ssid) && !modelData.active ? " · сохранена" : "")
                MaterialSymbol { visible: net.modelData.secure; text: "lock"; iconSize: 15; color: SysTheme.fgFaint }
                SButton {
                    text: net.modelData.active ? "Отключить" : "Подключить"
                    busy: page.connecting === net.modelData.ssid
                    onClicked: net.modelData.active ? Sh.run(["nmcli", "con", "down", "id", net.modelData.ssid], () => page.refresh(false)) : page.connect(net.modelData)
                }
            }
        }
    }

    SHeader { text: "Режим «в самолёте»" }
    SGroup {
        SRow {
            icon: "flight"
            title: "В самолёте"
            subtitle: "Выключает Wi‑Fi, мобильную сеть и Bluetooth"
            SToggle {
                id: airplane
                checked: false
                Component.onCompleted: Sh.run("nmcli radio all", o => airplane.checked = !/enabled/.test(o.split("\n")[1] ?? ""))
                onToggled: v => { airplane.checked = v; Sh.run(v ? "nmcli radio all off; bluetoothctl power off" : "nmcli radio all on; bluetoothctl power on", () => page.refresh(false)); }
            }
        }
    }

    SHeader { text: "Сохранённые подключения"; visible: page.saved.length > 0 }
    SGroup {
        visible: page.saved.length > 0
        Repeater {
            model: page.saved.filter(s => s.type !== "loopback" && s.type !== "bridge")
            SRow {
                id: sc
                required property var modelData
                readonly property bool vpn: modelData.type === "vpn" || modelData.type === "wireguard"
                icon: vpn ? "vpn_key" : modelData.type.includes("ethernet") ? "lan" : "wifi"
                iconColor: modelData.active ? SysTheme.accent : SysTheme.fgDim
                title: modelData.name
                subtitle: (vpn ? "VPN" : modelData.type.includes("ethernet") ? "Ethernet" : "Wi‑Fi") + (modelData.active ? " · активно" : "")
                SToggle {
                    visible: sc.vpn
                    checked: sc.modelData.active
                    onToggled: v => Sh.run(["nmcli", "con", v ? "up" : "down", "id", sc.modelData.name], (o, code) => { if (code !== 0) SysApp.toast("Ошибка VPN"); page.refresh(false); })
                }
                SButton {
                    icon: "delete"
                    implicitWidth: 34
                    onClicked: SysApp.confirm({ title: "Забыть «" + sc.modelData.name + "»?", text: "Пароль и настройки подключения будут удалены.", okText: "Забыть", danger: true }, () => Sh.run(["nmcli", "con", "delete", "id", sc.modelData.name], () => page.refresh(false)))
                }
            }
        }
    }

    SHeader { text: "Дополнительно" }
    SGroup {
        SRow {
            icon: "settings_ethernet"
            title: "Расширенные параметры сети"
            subtitle: "Статический IP, DNS, прокси, точки доступа, импорт VPN"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("command -v nm-connection-editor >/dev/null && exec nm-connection-editor; command -v kcmshell6 >/dev/null && exec kcmshell6 kcm_networkmanagement; exec kitty -1 nmtui")
        }
        SRow {
            icon: "public"
            title: "Открыть страницу входа сети"
            subtitle: "Для Wi‑Fi в кафе, гостиницах и т. п."
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached(["xdg-open", "http://nmcheck.gnome.org/"])
        }
    }
}
