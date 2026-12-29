pragma Singleton
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Services.Notifications
import Quickshell.Networking
import Quickshell.Bluetooth

Singleton {
    id: a
    readonly property bool preview: Quickshell.env("AERO_PREVIEW") === "1"
    readonly property string home: Quickshell.env("HOME")
    readonly property string bridge: Quickshell.shellDir + "/scripts/bridge.py"
    property var settings: ({theme:"auto", dayStart:7, nightStart:19, soundEnabled:true, soundVolume:0.24, reducedMotion:false, clipboardEnabled:true, dnd:false})
    property date now: new Date()
    readonly property bool dark: settings.theme === "dark" || (settings.theme === "auto" && (settings.dayStart < settings.nightStart ? (now.getHours() < settings.dayStart || now.getHours() >= settings.nightStart) : (now.getHours() >= settings.nightStart && now.getHours() < settings.dayStart)))
    readonly property color ink: dark ? "#ecfaff" : "#123e50"
    readonly property color muted: dark ? "#a5c4d2" : "#3e6575"
    readonly property color accent: dark ? "#79dce9" : "#087da5"
    readonly property color glass: dark ? "#ec123645" : "#eee6f7f8"
    readonly property color line: dark ? "#426677" : "#a2c6d1"
    readonly property color base: dark ? "#061e2b" : "#eaf8fb"
    readonly property string font: "Noto Sans"
    readonly property int duration: settings.reducedMotion ? 0 : 220
    property bool opened: preview
    property int category: 0
    property int selected: 0
    property string query: ""
    property string notice: ""
    property string dialogKind: ""
    property string dialogTitle: ""
    property string dialogDetail: ""
    property var dialogTarget: null
    property var workspaces: []
    property var clips: []
    property var notifications: []
    property var toast: null
    property real brightness: 0
    property bool brightnessAvailable: false
    property var jobs: []
    property var currentJob: null
    property real lastNavSound: 0
    property string appliedTheme: ""
    readonly property var categories: [
        {key:"apps", title:"Приложения", icon:"apps"},
        {key:"windows", title:"Окна", icon:"windows"},
        {key:"files", title:"Файлы", icon:"folder"},
        {key:"media", title:"Музыка", icon:"media"},
        {key:"network", title:"Подключения", icon:"network"},
        {key:"notifications", title:"Уведомления", icon:"bell"},
        {key:"clipboard", title:"Буфер", icon:"clipboard"},
        {key:"settings", title:"Настройки", icon:"settings"},
        {key:"power", title:"Сеанс", icon:"power"}
    ]
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var player: Mpris.players.values.length ? Mpris.players.values[0] : null
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool mutedAudio: sink && sink.audio ? sink.audio.muted : true
    readonly property var battery: UPower.displayDevice
    readonly property string batteryLabel: battery && battery.isPresent ? Math.round(battery.percentage * 100) + "%" : "Сеть"
    readonly property string networkLabel: {
        let devices = Networking.devices.values;
        for (let d of devices) for (let n of d.networks.values) if (n.connected) return n.name || "Ethernet";
        return Networking.wifiEnabled ? "Не подключено" : "Wi-Fi выкл."
    }
    readonly property var appEntries: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name).sort((x,y) => x.name.localeCompare(y.name))
    readonly property var rows: makeRows()
    onRowsChanged: if (selected >= rows.length) selected = Math.max(0,rows.length-1)
    onDarkChanged: syncTheme()
    onOpenedChanged: {
        if (opened) { refreshClips(); brightnessRead(); }
        else { dialogKind=""; query=""; }
    }
    PwObjectTracker { objects: [a.sink, Pipewire.defaultAudioSource] }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: a.now = new Date() }
    Timer { interval: 30000; repeat: true; running: true; onTriggered: a.brightnessRead() }
    Timer { id: noticeTimer; interval: 4000; onTriggered: a.notice = "" }
    Timer { id: toastTimer; interval: 5500; onTriggered: a.toast = null }
    Timer { id: startTimer; interval: 1200; running: true; onTriggered: { a.syncTheme(); a.brightnessRead(); if(!a.preview && Quickshell.env("AERO_LOGIN_SOUND")==="1") a.sound("login"); } }
    FileView {
        path: a.home + "/.config/aero-xmb/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { a.settings = JSON.parse(text()); a.syncTheme(); } catch(e) { a.feedback("Не удалось прочитать настройки"); } }
    }
    Process {
        id: backend
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (code, status) => {
            let job=a.currentJob, result=null;
            try { result=JSON.parse(stdout.text); } catch(e) {}
            if (code !== 0) a.feedback(result && result.error ? result.error : "Не удалось выполнить действие");
            if(job && job.done) job.done(result,code);
            a.currentJob=null; a.nextJob();
        }
    }
    Process {
        command: ["niri", "msg", "--json", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    let event=JSON.parse(data);
                    if(event.WorkspacesChanged) a.workspaces=event.WorkspacesChanged.workspaces;
                    if(event.WorkspaceActivated) {
                        let id=event.WorkspaceActivated.id;
                        a.workspaces=a.workspaces.map(w => Object.assign({},w,{is_active:w.output === a.workspaces.find(v=>v.id===id)?.output ? w.id===id : w.is_active, is_focused:event.WorkspaceActivated.focused ? w.id===id : w.is_focused}));
                    }
                } catch(e) {}
            }
        }
    }
    Loader {
        active: !a.preview
        sourceComponent: Component {
            NotificationServer {
                bodySupported: true; actionsSupported: true; imageSupported: true; persistenceSupported: true
                onNotification: n => {
                    n.tracked=true;
                    a.notifications=[n].concat(a.notifications.filter(old => old !== n));
                    while(a.notifications.length > 50) { let old=a.notifications[a.notifications.length-1]; a.notifications=a.notifications.slice(0,-1); if(old) old.dismiss(); }
                    if(!a.settings.dnd && !n.lastGeneration) { a.toast=n; toastTimer.restart(); a.sound("notification"); }
                }
            }
        }
    }
    SoundEffect { id: navSound; source: Qt.resolvedUrl("assets/sounds/navigate.wav"); volume: a.settings.soundVolume }
    SoundEffect { id: confirmSound; source: Qt.resolvedUrl("assets/sounds/confirm.wav"); volume: a.settings.soundVolume }
    SoundEffect { id: backSound; source: Qt.resolvedUrl("assets/sounds/back.wav"); volume: a.settings.soundVolume }
    SoundEffect { id: notificationSound; source: Qt.resolvedUrl("assets/sounds/notification.wav"); volume: a.settings.soundVolume }
    SoundEffect { id: loginSound; source: Qt.resolvedUrl("assets/sounds/login.wav"); volume: a.settings.soundVolume }
    SoundEffect { id: errorSound; source: Qt.resolvedUrl("assets/sounds/error.wav"); volume: a.settings.soundVolume }

    function job(args, done) { jobs=jobs.concat([{args:args,done:done}]); nextJob(); }
    function nextJob() { if(currentJob || backend.running || !jobs.length) return; currentJob=jobs[0]; jobs=jobs.slice(1); backend.command=["python3",bridge].concat(currentJob.args); backend.running=true; }
    function setting(key,value) { settings=Object.assign({},settings,{[key]:value}); job(["set",key,JSON.stringify(value)]); }
    function syncTheme() { let t=dark?"dark":"light"; if(t!==appliedTheme && !preview) { appliedTheme=t; job(["theme",t]); } }
    function brightnessRead() { job(["brightness"],(r,c)=>{if(r && !c){brightness=r.value;brightnessAvailable=r.available;}}); }
    function brightnessStep(delta) { job(["brightness",String(delta)],(r,c)=>{if(r && !c){brightness=r.value;feedback("Яркость "+r.value+"%");}}); }
    function volumeStep(delta) { if(sink && sink.audio){sink.audio.volume=Math.max(0,Math.min(1,sink.audio.volume+delta)); feedback("Громкость "+Math.round(sink.audio.volume*100)+"%");} }
    function toggleMute() { if(sink && sink.audio) sink.audio.muted=!sink.audio.muted; }
    function refreshClips() { job(["clipboard-list"],(r,c)=>{if(!c && r) clips=r;}); }
    function feedback(s) { notice=s; noticeTimer.restart(); }
    function sound(name) {
        if(!settings.soundEnabled) return;
        if(name==="navigate") { let t=Date.now(); if(t-lastNavSound<85)return; lastNavSound=t; }
        let s=({navigate:navSound,confirm:confirmSound,back:backSound,notification:notificationSound,login:loginSound,error:errorSound})[name];
        if(s){s.stop();s.play();}
    }
    function toggle() { opened=!opened; sound(opened?"confirm":"back"); }
    function show(key) { let i=categories.findIndex(c=>c.key===key); category=Math.max(0,i); selected=0; query=""; opened=true; }
    function moveCategory(delta) { category=(category+delta+categories.length)%categories.length; selected=0; query=""; sound("navigate"); }
    function moveItem(delta) { if(rows.length)selected=Math.max(0,Math.min(rows.length-1,selected+delta)); sound("navigate"); }
    function row(title,subtitle,icon,action,target,extra) { return Object.assign({title:title,subtitle:subtitle,icon:icon,action:action,target:target},extra||{}); }
    function makeRows() {
        let k=categories[category].key, result=[];
        if(query) {
            let q=query.toLocaleLowerCase();
            result=appEntries.filter(e => [e.name,e.genericName,e.comment,(e.keywords||[]).join(" ")].join(" ").toLocaleLowerCase().includes(q)).map(e=>row(e.name,e.genericName||e.comment||"Приложение",e.icon,"app",e,{appIcon:true}));
            let wins=ToplevelManager.toplevels.values.filter(w=>(w.title+" "+w.appId).toLocaleLowerCase().includes(q));
            return result.concat(wins.map(w=>row(w.title,w.appId,"windows","window",w)));
        }
        if(k==="apps") {
            let favorites=["firefox","Alacritty","hyprfm","obsidian","steam","spotify"];
            let list=appEntries.slice().sort((x,y)=>{let ix=favorites.findIndex(f=>x.id.toLowerCase().includes(f.toLowerCase())),iy=favorites.findIndex(f=>y.id.toLowerCase().includes(f.toLowerCase()));return (ix<0?99:ix)-(iy<0?99:iy) || x.name.localeCompare(y.name);});
            return list.map(e=>row(e.name,e.genericName||e.comment||"Открыть приложение",e.icon,"app",e,{appIcon:true}));
        }
        if(k==="windows") return ToplevelManager.toplevels.values.map(w=>row(w.title,w.appId+(w.activated?" · Активное окно":""),"windows","window",w));
        if(k==="files") return [row("HyprFM","Файловый менеджер · Super+E","folder","exec",["hyprfm"]),row("Домашняя папка",home,"folder","exec",["hyprfm",home]),row("Загрузки","Недавно загруженные файлы","download","exec",["hyprfm",home+"/Загрузки"]),row("Проекты","Исходники и конфигурации","folder","exec",["hyprfm",home+"/Projects"]),row("Obsidian","Заметки · Super+O","apps","exec",["obsidian"]),row("Синхронизация заметок","Существующий Obsidian → Google Drive sync","network","exec",[home+"/.local/bin/obsidian-sync-now"])];
        if(k==="media") {
            for(let p of Mpris.players.values) {
                result.push(row(p.trackTitle||p.identity,(p.trackArtist||p.identity)+" · "+(p.isPlaying?"Воспроизводится":"Пауза"),"media","player",p));
                result.push(row("Предыдущая",p.identity,"previous","previous",p));
                result.push(row("Следующая",p.identity,"next","next",p));
            }
            result.push(row("Громкость",Math.round(volume*100)+"% · − / +","volume","volume"));
            result.push(row(mutedAudio?"Включить звук":"Выключить звук","Системный аудиовыход","volume","mute"));
            for(let n of Pipewire.nodes.values) if(n.isSink && !n.isStream && n.audio) result.push(row(n.description||n.name,n===sink?"Текущий аудиовыход":"Выбрать аудиовыход","volume","sink",n));
            return result;
        }
        if(k==="network") {
            result.push(row("Wi-Fi",Networking.wifiEnabled?"Включён · Enter выключить":"Выключен · Enter включить","network","wifi"));
            for(let d of Networking.devices.values) for(let n of d.networks.values) result.push(row(n.name||"Ethernet",n.connected?"Подключено":(n.known?"Сохранённая сеть":(n.signalStrength!==undefined?"Сигнал "+n.signalStrength+"%":"Сеть")),"network","network",n));
            result.push(row("Другие настройки сети","VPN, Ethernet и корпоративные сети · nmtui","settings","exec",["alacritty","-e","nmtui"]));
            let adapter=Bluetooth.defaultAdapter;
            result.push(row("Bluetooth",adapter?(adapter.enabled?"Включён · Enter выключить":"Выключен · Enter включить"):"Адаптер не найден","bluetooth","bluetooth"));
            if(adapter && adapter.enabled) {
                result.push(row(adapter.discovering?"Остановить поиск":"Найти устройство","Обнаружение Bluetooth","bluetooth","bt-scan",adapter));
                for(let d of Bluetooth.devices.values) result.push(row(d.name||d.address,d.connected?"Подключено":d.paired?"Сопряжено":"Новое устройство","bluetooth","bt-device",d));
            }
            return result;
        }
        if(k==="notifications") {
            result.push(row(settings.dnd?"Разрешить уведомления":"Не беспокоить",settings.dnd?"Всплывающие уведомления отключены":"Уведомления со звуком","bell","dnd"));
            result.push(row("Очистить уведомления","Удалить историю этой сессии","close","clear-notifications"));
            return result.concat(notifications.filter(n=>n).map(n=>row(n.summary,n.appName+" · "+n.body,"bell","notification",n)));
        }
        if(k==="clipboard") {
            result.push(row(settings.clipboardEnabled?"Приостановить историю":"Включить историю","До 50 текстовых записей · хранится только на этом ПК","clipboard","clipboard-toggle"));
            result.push(row("Очистить историю","Удалить все сохранённые записи","close","clipboard-clear"));
            return result.concat(clips.map(c=>row(c.title,c.length+" символов · Enter скопировать · Delete удалить","clipboard","clip",c)));
        }
        if(k==="settings") return [
            row("Оформление",settings.theme==="auto"?"Авто · день "+settings.dayStart+":00 — "+settings.nightStart+":00":settings.theme==="light"?"Дневная тема":"Ночная тема","sun","theme"),
            row("Начало дня",settings.dayStart+":00 · − / + изменить","sun","dayStart"),
            row("Начало ночи",settings.nightStart+":00 · − / + изменить","moon","nightStart"),
            row("Яркость",brightnessAvailable?brightness+"% · − / +":"Подсветка недоступна","sun","brightness"),
            row("Громкость",Math.round(volume*100)+"% · − / +","volume","volume"),
            row("Звуки интерфейса",settings.soundEnabled?"Включены":"Выключены","media","sound"),
            row("Громкость интерфейса",Math.round(settings.soundVolume*100)+"% · − / +","volume","soundVolume"),
            row("Сокращённая анимация",settings.reducedMotion?"Включена":"Выключена","settings","motion"),
            row("Сочетания клавиш","Super: XMB · Ctrl+F: поиск · Esc: назад","keyboard","help"),
            row("Конфигурация","Открыть папку проекта","folder","exec",["hyprfm",Quickshell.shellDir + "/.."])
        ];
        if(k==="power") return [row("Заблокировать","Заблокировать экран, сохранив работу","lock","lock"),row("Сон","Заблокировать и приостановить работу","moon","suspend"),row("Выйти из сеанса","Закрыть текущую сессию niri","power","logout"),row("Перезагрузить","Перезапустить компьютер","power","reboot"),row("Выключить","Завершить работу компьютера","power","poweroff")];
        return result;
    }
    function adjust(delta) {
        let r=rows[selected]; if(!r)return;
        if(r.action==="volume")volumeStep(delta*0.05);
        else if(r.action==="brightness")brightnessStep(delta*5);
        else if(r.action==="soundVolume") {setting("soundVolume",Math.round(Math.max(0,Math.min(1,settings.soundVolume+delta*0.05))*100)/100);sound("confirm");}
        else if(r.action==="dayStart" || r.action==="nightStart")setting(r.action,(settings[r.action]+delta+24)%24);
    }
    function activate(index) {
        let r=rows[index===undefined?selected:index]; if(!r)return; sound("confirm");
        switch(r.action) {
        case "app": r.target.execute(); opened=false;break;
        case "exec": Quickshell.execDetached(r.target);opened=false;break;
        case "window": r.target.activate();opened=false;break;
        case "player": if(r.target.canTogglePlaying)r.target.togglePlaying();break;
        case "next": if(r.target.canGoNext)r.target.next();break;
        case "previous": if(r.target.canGoPrevious)r.target.previous();break;
        case "volume": volumeStep(0.05);break;
        case "brightness": brightnessStep(5);break;
        case "soundVolume": adjust(1);break;
        case "dayStart": case "nightStart": adjust(1);break;
        case "mute":toggleMute();break;
        case "sink":Pipewire.preferredDefaultAudioSink=r.target;break;
        case "wifi": Networking.wifiEnabled=!Networking.wifiEnabled;break;
        case "network":
            if(r.target.connected)r.target.disconnect();
            else if(r.target.known || r.target.security===0 || r.target.signalStrength===undefined)r.target.connect();
            else {dialogTitle="Подключиться к «"+r.target.name+"»";dialogDetail="Пароль сети передаётся NetworkManager и не записывается в проект.";dialogTarget=r.target;dialogKind="wifi";}
            break;
        case "bluetooth": if(Bluetooth.defaultAdapter)Bluetooth.defaultAdapter.enabled=!Bluetooth.defaultAdapter.enabled;break;
        case "bt-scan":r.target.discovering=!r.target.discovering;break;
        case "bt-device":
            if(r.target.connected)r.target.disconnect();else if(r.target.paired)r.target.connect();else {Quickshell.execDetached(["blueman-manager"]);feedback("Сопряжение устройства — в менеджере Bluetooth");}
            break;
        case "dnd":setting("dnd",!settings.dnd);break;
        case "clear-notifications": for(let n of notifications)if(n)n.dismiss();notifications=[];toast=null;break;
        case "notification":dialogTitle=r.target.summary;dialogDetail=r.target.body;dialogTarget=r.target;dialogKind="notification";break;
        case "clipboard-toggle":setting("clipboardEnabled",!settings.clipboardEnabled);refreshClips();break;
        case "clipboard-clear":job(["clipboard-clear"],()=>refreshClips());break;
        case "clip":job(["clipboard-copy",String(r.target.id)],()=>{opened=false;feedback("Скопировано");});break;
        case "theme":setting("theme",({auto:"light",light:"dark",dark:"auto"})[settings.theme]);break;
        case "sound":setting("soundEnabled",!settings.soundEnabled);break;
        case "motion":setting("reducedMotion",!settings.reducedMotion);break;
        case "help":dialogKind="help";dialogTitle="Клавиатура";dialogDetail="Super / Super+Space — XMB\n← → — категории · ↑ ↓ — пункты\nHome / End — начало и конец списка\nPageUp / PageDown — прокрутка\nEnter — выбрать · Esc — назад\nПечатайте для поиска · Ctrl+F — поиск\nAlt+H/J/K/L — навигация XMB\n− / + — изменить выбранную настройку\nSuper+Enter — терминал · Super+E — файлы\nSuper+B — Firefox · Super+O — Obsidian\nSuper+S — настройки · Super+V — буфер\nSuper+N — уведомления · Super+Alt+L — блокировка";break;
        case "lock":opened=false;job(["lock"]);break;
        default:dialogTitle=r.title+"?";dialogDetail="Сначала сохраните открытые документы.";dialogKind="power";dialogTarget=r.action;break;
        }
    }
    function deleteSelected() {
        let r=rows[selected];if(!r)return;
        if(r.action==="clip")job(["clipboard-remove",String(r.target.id)],()=>refreshClips());
        if(r.action==="notification"){notifications=notifications.filter(n=>n!==r.target);r.target.dismiss();}
    }
    function confirmPower() {
        let action=dialogTarget;dialogKind="";opened=false;
        if(action==="logout")Quickshell.execDetached(["niri","msg","action","quit"]);
        else if(action==="suspend")job(["lock"],(r,c)=>{if(!c)Quickshell.execDetached(["systemctl","suspend"]);});
        else if(action==="reboot" || action==="poweroff")Quickshell.execDetached(["systemctl",action]);
    }
}
