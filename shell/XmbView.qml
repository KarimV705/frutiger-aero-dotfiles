import QtQuick
import QtQuick.Controls
import Quickshell

FocusScope {
    id:view
    property real railStep: Math.min(140, width/10.5)
    property real originX: width * 0.29
    property real railY: height * 0.25
    readonly property var currentRow: Aero.rows[Aero.selected] || null
    focus:true
    WaveBackground { anchors.fill:parent }
    Rectangle {anchors.fill:parent;color:Aero.dark?"#18031523":"#18ffffff"}
    Text {x:52;y:44;text:"Aero";font.family:Aero.font;font.pixelSize:24;font.weight:Font.Light;color:Aero.ink}
    Text {x:52;y:81;text:Aero.dark?"Ночной океан":"Светлая вода";font.family:Aero.font;font.pixelSize:13;color:Aero.muted}
    Column {
        anchors {right:parent.right;top:parent.top;rightMargin:52;topMargin:38} spacing:4
        Text {anchors.right:parent.right;text:Qt.formatDateTime(Aero.now,"hh:mm");font.family:Aero.font;font.pixelSize:38;font.weight:Font.Light;color:Aero.ink}
        Text {anchors.right:parent.right;text:Aero.now.toLocaleDateString(Qt.locale("ru_RU"),"dddd, d MMMM");font.family:Aero.font;font.pixelSize:14;color:Aero.muted}
    }
    Glass {
        id:searchBox
        x:view.originX-40;y:railY-74;width:Math.min(600,view.width*0.47);height:44;radius:22
        Image {x:16;anchors.verticalCenter:parent.verticalCenter;source:Qt.resolvedUrl("assets/icons/search.svg");width:22;height:22}
        TextInput {
            id:search
            anchors {left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;leftMargin:50;rightMargin:20}
            color:Aero.ink;selectionColor:Aero.accent;selectedTextColor:Aero.base;font.family:Aero.font;font.pixelSize:15
            focus:true;clip:true;text:Aero.query
            onTextEdited: {Aero.query=text;Aero.selected=0;}
            Text {text:"Начните печатать для поиска";color:Aero.muted;font:parent.font;visible:!search.text;anchors.verticalCenter:parent.verticalCenter}
            Keys.onPressed: event => view.handleKey(event)
        }
    }
    Connections {
        target:Aero
        function onOpenedChanged(){if(Aero.opened)search.forceActiveFocus();}
        function onDialogKindChanged(){if(!Aero.dialogKind)search.forceActiveFocus();}
        function onQueryChanged(){if(search.text!==Aero.query)search.text=Aero.query;}
    }
    Item {
        y:railY;x:view.originX-Aero.category*view.railStep-38
        Behavior on x {NumberAnimation{duration:Aero.duration;easing.type:Easing.OutCubic}}
        Repeater {
            model:Aero.categories
            delegate:Item {
                required property var modelData
                required property int index
                x:index*view.railStep;width:view.railStep;height:112
                opacity:index===Aero.category?1:0.5
                Behavior on opacity{NumberAnimation{duration:Aero.duration}}
                Image {anchors.horizontalCenter:parent.horizontalCenter;y:0;width:58;height:58;source:Qt.resolvedUrl("assets/icons/"+modelData.icon+".svg");scale:index===Aero.category?1.18:0.88;Behavior on scale{NumberAnimation{duration:Aero.duration;easing.type:Easing.OutCubic}}}
                Text {y:76;anchors.horizontalCenter:parent.horizontalCenter;text:modelData.title;color:Aero.ink;font.family:Aero.font;font.pixelSize:14;font.weight:index===Aero.category?Font.DemiBold:Font.Normal}
                Rectangle{width:24;height:2;radius:1;color:Aero.accent;y:105;anchors.horizontalCenter:parent.horizontalCenter;visible:index===Aero.category}
                MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:{Aero.category=index;Aero.selected=0;Aero.query="";search.forceActiveFocus();Aero.sound("navigate");}}
            }
        }
    }
    ListView {
        id:list
        x:view.originX-40;y:railY+132;width:Math.min(590,view.width*0.43);height:parent.height-y-92
        clip:true;spacing:4;model:Aero.rows;currentIndex:Aero.selected
        highlightMoveDuration:Aero.duration
        preferredHighlightBegin:0;preferredHighlightEnd:height-70
        highlightRangeMode:ListView.ApplyRange
        boundsBehavior:Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar{policy:ScrollBar.AsNeeded}
        onCurrentIndexChanged:positionViewAtIndex(currentIndex,ListView.Contain)
        delegate:Item {
            id:entry
            required property var modelData
            required property int index
            width:list.width-14;height:72
            Glass {anchors.fill:parent;visible:entry.index===Aero.selected;border.color:Aero.accent;border.width:1;radius:13}
            Image {id:entryIcon;x:16;anchors.verticalCenter:parent.verticalCenter;width:36;height:36;source:entry.modelData.appIcon?Quickshell.iconPath(entry.modelData.icon,"application-x-executable"):Qt.resolvedUrl("assets/icons/"+entry.modelData.icon+".svg");fillMode:Image.PreserveAspectFit}
            Column {
                anchors {left:entryIcon.right;right:parent.right;verticalCenter:parent.verticalCenter;leftMargin:16;rightMargin:18} spacing:5
                Text{text:entry.modelData.title;width:parent.width;elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:17;font.weight:entry.index===Aero.selected?Font.Medium:Font.Normal;color:Aero.ink;textFormat:Text.PlainText}
                Text{text:entry.modelData.subtitle;width:parent.width;elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:12;color:Aero.muted;textFormat:Text.PlainText}
            }
            MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:{Aero.selected=entry.index;search.forceActiveFocus();}onDoubleClicked:Aero.activate(entry.index)}
        }
        Text {visible:!Aero.rows.length;anchors.centerIn:parent;text:Aero.query?"Ничего не найдено":"Пока здесь пусто";font.family:Aero.font;font.pixelSize:18;color:Aero.muted}
    }
    Column {
        x:view.width*0.69;y:view.height*0.44;width:view.width*0.24;spacing:18
        Image {source:currentRow?(currentRow.appIcon?Quickshell.iconPath(currentRow.icon,"application-x-executable"):Qt.resolvedUrl("assets/icons/"+currentRow.icon+".svg")):"";width:88;height:88;fillMode:Image.PreserveAspectFit}
        Text {text:currentRow?currentRow.title:"";width:parent.width;wrapMode:Text.Wrap;maximumLineCount:3;elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:30;font.weight:Font.Light;color:Aero.ink;textFormat:Text.PlainText}
        Text {text:currentRow?currentRow.subtitle:"";width:parent.width;wrapMode:Text.Wrap;maximumLineCount:5;elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:15;lineHeight:1.35;color:Aero.muted;textFormat:Text.PlainText}
        Text {text:Aero.rows.length?(Aero.selected+1)+" / "+Aero.rows.length:"";font.family:Aero.font;font.pixelSize:13;color:Aero.muted}
    }
    Text {x:52;anchors.bottom:parent.bottom;anchors.bottomMargin:30;text:"← →  Категория     ↑ ↓  Выбор     Enter  Открыть     Esc  Рабочий стол";font.family:Aero.font;font.pixelSize:13;color:Aero.muted}
    Text {anchors {right:parent.right;bottom:parent.bottom;rightMargin:52;bottomMargin:30} text:Aero.networkLabel+"    "+Aero.batteryLabel;font.family:Aero.font;font.pixelSize:13;color:Aero.muted}
    Rectangle {
        anchors.fill:parent;visible:!!Aero.dialogKind;color:"#88071722"
        MouseArea{anchors.fill:parent;onClicked:{Aero.dialogKind="";}}
        Glass {
            id:dialog;anchors.centerIn:parent;width:Math.min(600,parent.width-80);height:Math.min(dialogColumn.implicitHeight+56,parent.height-100);radius:20
            MouseArea{anchors.fill:parent}
            Column {
                id:dialogColumn;anchors {left:parent.left;right:parent.right;top:parent.top;margins:28} spacing:18
                Text{text:Aero.dialogTitle;width:parent.width;wrapMode:Text.Wrap;font.family:Aero.font;font.pixelSize:24;color:Aero.ink;textFormat:Text.PlainText}
                Text{text:Aero.dialogDetail;width:parent.width;wrapMode:Text.Wrap;maximumLineCount:15;elide:Text.ElideRight;font.family:Aero.font;font.pixelSize:14;lineHeight:1.3;color:Aero.muted;textFormat:Text.PlainText}
                TextField {
                    id:password;visible:Aero.dialogKind==="wifi";width:parent.width;height:46;echoMode:TextInput.Password;placeholderText:"Пароль Wi-Fi";color:Aero.ink;font.family:Aero.font
                    background:Rectangle{color:Aero.base;radius:8;border.color:Aero.accent;border.width:2}
                    onVisibleChanged:if(visible){text="";forceActiveFocus();}
                    onAccepted:view.dialogAccept()
                    Keys.onEscapePressed:{Aero.dialogKind="";text="";}
                }
                Flow {
                    width:parent.width;spacing:8
                    Repeater {
                        model:Aero.dialogKind==="notification" && Aero.dialogTarget ? Aero.dialogTarget.actions:[]
                        delegate:AeroButton{required property var modelData;text:modelData.text;onClicked:{modelData.invoke();Aero.dialogKind="";}}
                    }
                }
                Row {spacing:10
                    AeroButton{id:acceptButton;text:Aero.dialogKind==="wifi"?"Подключить":"Подтвердить";primary:true;visible:Aero.dialogKind==="power" || Aero.dialogKind==="wifi";onClicked:view.dialogAccept();Keys.onEscapePressed:Aero.dialogKind=""}
                    AeroButton{text:Aero.dialogKind==="power" || Aero.dialogKind==="wifi"?"Отмена":"Закрыть";onClicked:Aero.dialogKind="";Keys.onEscapePressed:Aero.dialogKind=""}
                }
            }
            Connections {target:Aero;function onDialogKindChanged(){if(Aero.dialogKind && Aero.dialogKind!=="wifi")acceptButton.forceActiveFocus();}}
        }
    }
    function dialogAccept(){
        if(Aero.dialogKind==="wifi") {let n=Aero.dialogTarget;n.connectWithPsk(password.text);password.text="";Aero.dialogKind="";Aero.feedback("Подключение к сети…");}
        else if(Aero.dialogKind==="power")Aero.confirmPower();
    }
    function handleKey(e){
        if(Aero.dialogKind)return;
        let alt=(e.modifiers & Qt.AltModifier)!==0;
        if(e.key===Qt.Key_Escape){if(Aero.query){Aero.query="";}else {Aero.opened=false;Aero.sound("back");}}
        else if(e.key===Qt.Key_Left || (alt && e.key===Qt.Key_H))Aero.moveCategory(-1);
        else if(e.key===Qt.Key_Right || (alt && e.key===Qt.Key_L))Aero.moveCategory(1);
        else if(e.key===Qt.Key_Up || (alt && e.key===Qt.Key_K))Aero.moveItem(-1);
        else if(e.key===Qt.Key_Down || (alt && e.key===Qt.Key_J))Aero.moveItem(1);
        else if(e.key===Qt.Key_PageDown)Aero.moveItem(6);
        else if(e.key===Qt.Key_PageUp)Aero.moveItem(-6);
        else if(e.key===Qt.Key_Home && !Aero.query)Aero.selected=0;
        else if(e.key===Qt.Key_End && !Aero.query)Aero.selected=Math.max(0,Aero.rows.length-1);
        else if(e.key===Qt.Key_Return || e.key===Qt.Key_Enter)Aero.activate();
        else if(e.key===Qt.Key_Delete && !Aero.query)Aero.deleteSelected();
        else if((e.key===Qt.Key_Minus || e.key===Qt.Key_Plus || e.key===Qt.Key_Equal) && Aero.categories[Aero.category].key==="settings" && !Aero.query)Aero.adjust(e.key===Qt.Key_Minus?-1:1);
        else if(e.key===Qt.Key_F && (e.modifiers & Qt.ControlModifier)){search.forceActiveFocus();search.selectAll();}
        else return;
        e.accepted=true;
    }
}
