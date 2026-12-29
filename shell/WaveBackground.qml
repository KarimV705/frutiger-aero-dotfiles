import QtQuick
import QtQuick.Shapes

Rectangle {
    id: bg
    property bool dark: Aero.dark
    gradient: Gradient {
        GradientStop { position: 0; color: bg.dark ? "#061725" : "#d8f6fb" }
        GradientStop { position: 0.5; color: bg.dark ? "#143e52" : "#a4dbe9" }
        GradientStop { position: 1; color: bg.dark ? "#052b38" : "#4ea7b8" }
    }
    Canvas {
        id: waves; anchors.fill: parent
        renderStrategy: Canvas.Threaded
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target:bg; function onDarkChanged(){waves.requestPaint();} }
        onPaint: {
            let c=getContext("2d");c.reset();let w=width,h=height;
            let light=c.createRadialGradient(w*.78,h*.1,1,w*.78,h*.1,w*.65);
            light.addColorStop(0,bg.dark?"#24536a":"#f7ffff"); light.addColorStop(1,"transparent");
            c.fillStyle=light;c.fillRect(0,0,w,h);
            for(let i=0;i<5;i++) {
                let offset=i*h*.018;
                c.beginPath();c.moveTo(-40,h*.65+offset);
                c.bezierCurveTo(w*.22,h*.88+offset,w*.40,h*.35+offset,w*.65,h*.60+offset);
                c.bezierCurveTo(w*.82,h*.77+offset,w*.90,h*.51+offset,w+40,h*.57+offset);
                c.lineTo(w+40,h+20);c.lineTo(-40,h+20);c.closePath();
                let grad=c.createLinearGradient(0,h*.53,0,h);
                grad.addColorStop(0,bg.dark?(i===0?"#557ec6c6":"#185faeaf"):(i===0?"#aaf4ffff":"#55d3ffed"));
                grad.addColorStop(1,bg.dark?"#000c2235":"#0047b8b2");
                c.fillStyle=grad;c.fill();
                c.strokeStyle=bg.dark?"#3073cbd6":"#80f1ffff";c.lineWidth=i===0?2:1;c.stroke();
            }
            // A restrained field of small air bubbles, drawn only when the theme changes.
            for(let i=0;i<13;i++) {
                let x=w*(.60+(i*37%31)/100),y=h*(.57+(i*23%35)/100),r=2+(i*7%14);
                c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.strokeStyle=bg.dark?"#185fcece":"#50eaffff";c.lineWidth=1;c.stroke();
                c.beginPath();c.arc(x-r*.25,y-r*.3,Math.max(1,r*.14),0,Math.PI*2);c.fillStyle=bg.dark?"#3070dddd":"#b3ffffff";c.fill();
            }
        }
    }
}
