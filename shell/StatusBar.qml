import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Item {
    id:bar
    property var host
    Glass {anchors {fill:parent;leftMargin:12;rightMargin:12;topMargin:6;bottomMargin:2}radius:13}
    Row {
        x:25;anchors.verticalCenter:parent.verticalCenter;spacing:5
        Rectangle {
            width:42;height:32;radius:9;color:homeMouse.containsMouse?Aero.line:"transparent"
            Image {anchors.centerIn:parent;source:Qt.resolvedUrl("assets/icons/apps.svg");width:22;height:22}
            MouseArea{id:homeMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:Aero.toggle()}
        }
        Repeater {
            model:Aero.workspaces
            delegate:Rectangle {
                required property var modelData
                width:30;height:30;radius:8;color:modelData.is_focused?Aero.accent:"transparent"
                Text {anchors.centerIn:parent;text:modelData.idx;font.family:Aero.font;font.pixelSize:13;color:modelData.is_focused?Aero.base:Aero.ink}
                MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Quickshell.execDetached(["niri","msg","action","focus-workspace",String(modelData.idx)])}
            }
        }
    }
    Text {anchors.centerIn:parent;text:Aero.now.toLocaleDateString(Qt.locale("ru_RU"),"ddd, d MMM") + "  ·  " + Qt.formatDateTime(Aero.now,"hh:mm");font.family:Aero.font;font.pixelSize:13;color:Aero.ink;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("settings")}}
    Row {
        anchors {right:parent.right;rightMargin:26;verticalCenter:parent.verticalCenter}spacing:16
        Item {
            width:Math.min(190,title.implicitWidth);height:34;visible:!!Aero.player
            Text{id:title;anchors.verticalCenter:parent.verticalCenter;width:parent.width;text:Aero.player?(Aero.player.isPlaying?"♫  ":"Ⅱ  ")+(Aero.player.trackTitle||Aero.player.identity):"";elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:12;color:Aero.muted;textFormat:Text.PlainText}
            MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("media")}
        }
        Row {
            spacing:10;height:34
            Repeater {
                model:SystemTray.items
                delegate:Item {
                    id:trayItem;required property var modelData
                    width:22;height:34
                    Image{anchors.centerIn:parent;width:20;height:20;source:trayItem.modelData.icon}
                    MouseArea {anchors.fill:parent;acceptedButtons:Qt.LeftButton|Qt.RightButton|Qt.MiddleButton;cursorShape:Qt.PointingHandCursor
                        onClicked:e=>{if(e.button===Qt.RightButton || trayItem.modelData.onlyMenu){let p=trayItem.mapToItem(bar,0,34);trayItem.modelData.display(bar.host,p.x,p.y);}else if(e.button===Qt.MiddleButton)trayItem.modelData.secondaryActivate();else trayItem.modelData.activate();}
                        onWheel:e=>trayItem.modelData.scroll(e.angleDelta.y,false)
                    }
                }
            }
        }
        Text{height:34;verticalAlignment:Text.AlignVCenter;text:Aero.networkLabel.length>20?Aero.networkLabel.slice(0,18)+"…":Aero.networkLabel;font.family:Aero.font;font.pixelSize:12;color:Aero.ink;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("network")}}
        Text{height:34;verticalAlignment:Text.AlignVCenter;text:Aero.mutedAudio?"Звук выкл.":Math.round(Aero.volume*100)+"%";font.family:Aero.font;font.pixelSize:12;color:Aero.ink;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("media");onWheel:e=>Aero.volumeStep(e.angleDelta.y>0?.05:-.05)}}
        Text{height:34;verticalAlignment:Text.AlignVCenter;text:Aero.batteryLabel;font.family:Aero.font;font.pixelSize:12;color:Aero.ink;MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("power")}}
        Item {width:27;height:34;Image{width:20;height:20;anchors.centerIn:parent;source:Qt.resolvedUrl("assets/icons/bell.svg")}Rectangle{visible:Aero.notifications.length>0;width:6;height:6;radius:3;color:Aero.accent;x:23;y:5}MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:Aero.show("notifications")}}
    }
}
