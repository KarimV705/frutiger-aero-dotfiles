import QtQuick
Rectangle {
    radius: 16
    color: Aero.glass
    border.width: 1
    border.color: Aero.line
    Rectangle { anchors { left:parent.left;right:parent.right;top:parent.top; margins:1 } height:parent.height*0.42;radius:parent.radius-1;opacity:Aero.dark?0.035:0.22;gradient:Gradient{GradientStop{position:0;color:"white"}GradientStop{position:1;color:"transparent"}} }
}
