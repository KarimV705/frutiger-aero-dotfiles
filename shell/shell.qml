import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id:root
    IpcHandler {
        target:"shell"
        function toggle():void {Aero.toggle();}
        function open(page:string):void {Aero.show(page);}
        function close():void {Aero.opened=false;}
        function search(text:string):void {Aero.opened=true;Aero.query=text;Aero.selected=0;}
        function navigate(delta:int):void {Aero.moveItem(delta);}
        function category(delta:int):void {Aero.moveCategory(delta);}
        function activate():void {Aero.activate();}
        function volume(delta:int):void {Aero.volumeStep(delta/100);}
        function mute():void {Aero.toggleMute();}
        function mic():void {Quickshell.execDetached(["wpctl","set-mute","@DEFAULT_AUDIO_SOURCE@","toggle"]);}
        function brightness(delta:int):void {Aero.brightnessStep(delta);}
        function media(action:string):void {if(Aero.player){if(action==="next")Aero.player.next();else if(action==="previous")Aero.player.previous();else if(action==="pause")Aero.player.pause();else Aero.player.togglePlaying();}}
        function theme(mode:string):void {if(["auto","light","dark"].includes(mode))Aero.setting("theme",mode);}
        function lock():void {Aero.opened=false;Aero.job(["lock"]);}
        function state():string {return JSON.stringify({opened:Aero.opened,theme:Aero.dark?"dark":"light",category:Aero.categories[Aero.category].key,selected:Aero.selected,rows:Aero.rows.length,applications:Aero.appEntries.length,workspaces:Aero.workspaces.length,notifications:Aero.notifications.length,volume:Aero.volume,brightness:Aero.brightness,sound:Aero.settings.soundEnabled});}
    }
    Loader {active:!Aero.preview;sourceComponent:Component{AuthDialog{}}}
    Process {
        command:["wl-paste","--type","text","--watch","python3",Aero.bridge,"clipboard-store"]
        running:!Aero.preview && Aero.settings.clipboardEnabled
        stderr:StdioCollector{}
    }
    Variants {
        model:Quickshell.screens
        delegate:Component {
            Scope {
                required property var modelData
                PanelWindow {
                    id:wallpaper;screen:modelData;visible:!Aero.preview
                    anchors {left:true;right:true;top:true;bottom:true}
                    WlrLayershell.layer:WlrLayer.Background
                    exclusionMode:ExclusionMode.Ignore
                    mask:Region{}
                    Component.onCompleted:WlrLayershell.namespace="aero-wallpaper"
                    WaveBackground {anchors.fill:parent}
                }
                PanelWindow {
                    id:bar;screen:modelData;visible:!Aero.preview
                    anchors {left:true;right:true;top:true}
                    implicitHeight:48;exclusiveZone:50;color:"transparent"
                    Component.onCompleted:WlrLayershell.namespace="aero-bar"
                    StatusBar{anchors.fill:parent;host:bar}
                }
                PanelWindow {
                    id:center;screen:modelData;visible:Aero.opened
                    anchors {left:true;right:true;top:true;bottom:true}
                    WlrLayershell.layer:WlrLayer.Overlay
                    WlrLayershell.keyboardFocus:Aero.opened?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
                    exclusionMode:ExclusionMode.Ignore
                    Component.onCompleted:WlrLayershell.namespace="aero-xmb"
                    XmbView{anchors.fill:parent}
                }
                PanelWindow {
                    id:osd;screen:modelData;visible:!!Aero.notice
                    anchors {bottom:true}implicitWidth:500;implicitHeight:90;color:"transparent"
                    WlrLayershell.layer:WlrLayer.Overlay
                    exclusionMode:ExclusionMode.Ignore
                    mask:Region{}
                    Component.onCompleted:WlrLayershell.namespace="aero-osd"
                    Glass {anchors {fill:parent;margins:14}radius:14
                        Text{anchors {fill:parent;margins:15}text:Aero.notice;color:Aero.ink;font.family:Aero.font;font.pixelSize:15;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter;wrapMode:Text.Wrap;textFormat:Text.PlainText}
                    }
                }
                PanelWindow {
                    id:toast;screen:modelData;visible:!!Aero.toast && !Aero.opened
                    anchors {top:true;right:true}implicitWidth:390;implicitHeight:156;color:"transparent"
                    WlrLayershell.layer:WlrLayer.Overlay;exclusionMode:ExclusionMode.Ignore
                    Component.onCompleted:WlrLayershell.namespace="aero-notification"
                    Glass {anchors {fill:parent;leftMargin:8;rightMargin:18;topMargin:58;bottomMargin:4}radius:14
                        Column {anchors {fill:parent;margins:16}spacing:6
                            Text{text:Aero.toast?Aero.toast.summary:"";width:parent.width;elide:Text.ElideRight;color:Aero.ink;font.family:Aero.font;font.pixelSize:15;textFormat:Text.PlainText}
                            Text{text:Aero.toast?Aero.toast.body:"";width:parent.width;elide:Text.ElideRight;color:Aero.muted;font.family:Aero.font;font.pixelSize:12;textFormat:Text.PlainText}
                        }
                        MouseArea{anchors.fill:parent;acceptedButtons:Qt.LeftButton|Qt.RightButton;cursorShape:Qt.PointingHandCursor;onClicked:e=>{if(e.button===Qt.RightButton)Aero.toast=null;else {Aero.show("notifications");Aero.toast=null;}}}
                    }
                }
            }
        }
    }
}
