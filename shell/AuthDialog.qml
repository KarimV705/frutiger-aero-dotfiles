import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

Scope {
    PolkitAgent {id:agent}
    PanelWindow {
        id:auth
        visible:agent.isActive
        implicitWidth:560;implicitHeight:330
        color:"transparent"
        WlrLayershell.layer:WlrLayer.Overlay
        WlrLayershell.keyboardFocus:WlrKeyboardFocus.Exclusive
        exclusionMode:ExclusionMode.Ignore
        Component.onCompleted: WlrLayershell.namespace="aero-auth"
        onVisibleChanged:if(visible){input.text="";input.forceActiveFocus();}
        Glass {anchors.fill:parent;radius:20
            Column {
                anchors {fill:parent;margins:28}spacing:16
                Text{text:"Системная авторизация";color:Aero.ink;font.family:Aero.font;font.pixelSize:22}
                Text{text:agent.flow?agent.flow.message:"";width:parent.width;wrapMode:Text.Wrap;color:Aero.muted;font.family:Aero.font;font.pixelSize:13;textFormat:Text.PlainText}
                TextField {
                    id:input;width:parent.width;height:44;font.family:Aero.font;color:Aero.ink
                    placeholderText:agent.flow?agent.flow.inputPrompt:"Пароль"
                    echoMode:agent.flow && agent.flow.responseVisible?TextInput.Normal:TextInput.Password
                    enabled:!!agent.flow && agent.flow.isResponseRequired
                    background:Rectangle{color:Aero.base;radius:8;border.color:Aero.accent;border.width:2}
                    onAccepted:submit()
                    Keys.onEscapePressed:if(agent.flow)agent.flow.cancelAuthenticationRequest()
                }
                Text{text:agent.flow?agent.flow.supplementaryMessage:"";width:parent.width;wrapMode:Text.Wrap;font.family:Aero.font;font.pixelSize:12;color:"#d47d62";textFormat:Text.PlainText}
                Row {spacing:10
                    AeroButton{text:"Подтвердить";primary:true;enabled:input.enabled;onClicked:submit()}
                    AeroButton{text:"Отмена";onClicked:if(agent.flow)agent.flow.cancelAuthenticationRequest()}
                }
            }
        }
        function submit(){if(agent.flow && agent.flow.isResponseRequired){agent.flow.submit(input.text);input.text="";}}
    }
}
