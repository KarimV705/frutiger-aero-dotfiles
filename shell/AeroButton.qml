import QtQuick
import QtQuick.Controls
Button {
    id:b
    property bool primary: false
    implicitHeight: 40
    implicitWidth: Math.max(100,contentItem.implicitWidth+32)
    font.family: Aero.font
    font.pixelSize: 14
    contentItem: Text {text:b.text;font:b.font;color:b.primary?(Aero.dark?"#082e3d":"white"):Aero.ink;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter;textFormat:Text.PlainText}
    background: Rectangle { radius:10;color:b.down?Aero.line:b.primary?Aero.accent:b.hovered?(Aero.dark?"#365867":"#ffffff"):Aero.glass;border.width:b.activeFocus?2:1;border.color:b.activeFocus?Aero.accent:Aero.line }
}
