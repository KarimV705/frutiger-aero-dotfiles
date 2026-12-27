import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: shell

    property int categoryIndex: 0
    property int itemIndex: 0
    property bool closing: false
    property real railReveal: 1.0
    property string searchQuery: ""
    property var allApplications: []

    // Keep the first pass deliberately curated. Commands can be changed here
    // without touching the visual layout.
    property var categories: [
        {
            title: "ВСЕ",
            glyph: "⌘",
            tint: "#79cfff",
            items: []
        },
        {
            title: "МЕДИА",
            glyph: "♫",
            tint: "#65c8ff",
            items: [
                { title: "Музыка", subtitle: "Открыть музыкальный плеер", glyph: "♫", command: "playerctl play-pause" },
                { title: "Видео", subtitle: "Запустить VLC", glyph: "▶", command: "vlc" },
                { title: "Снимки", subtitle: "Папка с изображениями", glyph: "▧", command: "xdg-open ~/Изображения" }
            ]
        },
        {
            title: "ПРИЛОЖЕНИЯ",
            glyph: "▦",
            tint: "#b89cff",
            items: [
                { title: "Терминал", subtitle: "Открыть Ghostty", glyph: ">_", command: "ghostty" },
                { title: "Файлы", subtitle: "Открыть файловый менеджер", glyph: "□", command: "thunar" },
                { title: "Браузер", subtitle: "Открыть Firefox", glyph: "◎", command: "firefox" }
            ]
        },
        {
            title: "ИГРЫ",
            glyph: "✦",
            tint: "#ff9dc4",
            items: [
                { title: "Steam", subtitle: "Игровая библиотека", glyph: "S", command: "steam" },
                { title: "Lutris", subtitle: "Игры из разных источников", glyph: "L", command: "lutris" }
            ]
        },
        {
            title: "СИСТЕМА",
            glyph: "⌁",
            tint: "#8de0bd",
            items: [
                { title: "Настройки", subtitle: "Параметры системы", glyph: "⚙", command: "systemsettings" },
                { title: "Мониторинг", subtitle: "Проверить процессы", glyph: "⌁", command: "btop" },
                { title: "Выключение", subtitle: "Открыть меню питания", glyph: "◌", command: "niri msg action quit" }
            ]
        }
    ]

    function currentCategory() {
        return categories[categoryIndex]
    }

    function filteredApplications() {
        var query = searchQuery.toLocaleLowerCase()
        if (!query)
            return allApplications

        return allApplications.filter(function(app) {
            return (app.searchText || "").indexOf(query) !== -1
        })
    }

    function currentItems() {
        if (categoryIndex === 0)
            return filteredApplications()
        return currentCategory().items
    }

    function rebuildApplications() {
        var entries = DesktopEntries.applications.values
        var result = []

        for (var i = 0; i < entries.length; ++i) {
            var entry = entries[i]
            if (!entry || entry.noDisplay || !entry.name)
                continue

            var generic = entry.genericName || entry.comment || "Приложение"
            var keywords = entry.keywords ? entry.keywords.join(" ") : ""
            result.push({
                title: entry.name,
                subtitle: generic,
                glyph: "●",
                entry: entry,
                searchText: (entry.name + " " + generic + " " + keywords).toLocaleLowerCase()
            })
        }

        result.sort(function(a, b) {
            return a.title.localeCompare(b.title, undefined, { sensitivity: "base" })
        })
        allApplications = result
        if (categoryIndex === 0)
            itemIndex = Math.min(itemIndex, Math.max(0, currentItems().length - 1))
    }

    function appendSearchCharacter(character) {
        if (categoryIndex !== 0)
            selectCategory(0)
        searchQuery += character
        itemIndex = 0
    }

    function clearSearchCharacter() {
        if (categoryIndex !== 0)
            return
        searchQuery = searchQuery.slice(0, -1)
        itemIndex = 0
    }

    function selectCategory(index) {
        railReveal = 0
        categoryIndex = index
        itemIndex = 0
        if (index !== 0)
            searchQuery = ""
        railRevealTimer.restart()
    }

    function moveCategory(delta) {
        selectCategory((categoryIndex + delta + categories.length) % categories.length)
    }

    function moveItem(delta) {
        var count = currentItems().length
        itemIndex = (itemIndex + delta + count) % count
    }

    function activate() {
        var item = currentItems()[itemIndex]
        if (!item)
            return

        if (item.entry) {
            item.entry.execute()
            closing = true
            Qt.quit()
            return
        }

        runner.command = ["sh", "-lc", item.command]
        runner.running = true
        closing = true
    }

    Process {
        id: runner
        onExited: Qt.quit()
    }

    Timer {
        id: railRevealTimer
        interval: 35
        onTriggered: shell.railReveal = 1
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { shell.rebuildApplications() }
    }

    Component.onCompleted: rebuildApplications()

    PanelWindow {
        id: window
        visible: !shell.closing
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: content
            anchors.fill: parent
            focus: true

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    shell.closing = true
                    Qt.quit()
                } else if (event.key === Qt.Key_Backspace) {
                    shell.clearSearchCharacter()
                } else if (shell.categoryIndex === 0 && event.text && event.text.length > 0 && !(event.modifiers & Qt.ControlModifier) && !(event.modifiers & Qt.AltModifier)) {
                    shell.appendSearchCharacter(event.text)
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_A) {
                    shell.moveCategory(-1)
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D) {
                    shell.moveCategory(1)
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_W) {
                    shell.moveItem(-1)
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_S) {
                    shell.moveItem(1)
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Space) {
                    shell.activate()
                }
                event.accepted = true
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    opacity: 0.14
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#ffffff" }
                        GradientStop { position: 0.38; color: "#eaf7ff" }
                        GradientStop { position: 1.0; color: "#cfe7f3" }
                    }
                }

                // A soft white stage for the XMB, while the desktop remains
                // visible above and below it.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Math.min(430, parent.height * 0.48)
                    opacity: 0.94
                    gradient: Gradient {
                        GradientStop { position: 0.00; color: "#00ffffff" }
                        GradientStop { position: 0.16; color: "#e5ffffff" }
                        GradientStop { position: 0.34; color: "#ffffffff" }
                        GradientStop { position: 0.66; color: "#ffffffff" }
                        GradientStop { position: 0.84; color: "#e5ffffff" }
                        GradientStop { position: 1.00; color: "#00ffffff" }
                    }
                }

                // Slow, translucent PSP-like ribbons floating through the
                // empty space behind the interface.
                Canvas {
                    id: floatingRibbons
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Math.min(430, parent.height * 0.48)
                    opacity: 0.68
                    property real phase: 0

                    onPhaseChanged: requestPaint()

                    Timer {
                        interval: 700
                        running: true
                        repeat: true
                        onTriggered: floatingRibbons.phase += 0.018
                    }

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)

                        var ribbons = [
                            { y: 0.12, color: "#1976c5", width: 2.6, drift: 1.00 },
                            { y: 0.31, color: "#2a91db", width: 2.2, drift: 0.82 },
                            { y: 0.50, color: "#155bb0", width: 3.2, drift: 1.12 },
                            { y: 0.69, color: "#398ee0", width: 2.3, drift: 0.92 },
                            { y: 0.88, color: "#164d9b", width: 2.7, drift: 1.05 }
                        ]

                        for (var i = 0; i < ribbons.length; ++i) {
                            var ribbon = ribbons[i]
                            var offset = phase + i * 0.85
                            var base = height * ribbon.y
                            var sway = height * 0.23 * ribbon.drift

                            ctx.beginPath()
                            ctx.moveTo(-40, base + Math.sin(offset) * sway)
                            ctx.bezierCurveTo(
                                width * 0.22, base - sway * 1.8 + Math.sin(offset + 1.1) * sway,
                                width * 0.42, base + sway * 1.6 + Math.sin(offset + 2.0) * sway,
                                width * 0.62, base + Math.sin(offset + 2.8) * sway
                            )
                            ctx.bezierCurveTo(
                                width * 0.80, base - sway * 1.3 + Math.sin(offset + 3.7) * sway,
                                width * 0.92, base + sway * 1.4 + Math.sin(offset + 4.5) * sway,
                                width + 40, base + Math.sin(offset + 5.2) * sway
                            )

                            ctx.strokeStyle = ribbon.color
                            ctx.lineCap = "round"

                            // A pair of wide translucent strokes creates a
                            // cheap glow without an expensive full-screen blur.
                            ctx.globalAlpha = 0.14
                            ctx.lineWidth = ribbon.width * 3.4
                            ctx.stroke()

                            ctx.globalAlpha = 0.12
                            ctx.lineWidth = ribbon.width * 1.8
                            ctx.stroke()

                            ctx.globalAlpha = 0.78
                            ctx.lineWidth = ribbon.width
                            ctx.stroke()
                        }

                        ctx.globalAlpha = 1
                    }
                }

                // Wide, quiet aero highlight.
                Rectangle {
                    x: parent.width * 0.52
                    y: -parent.height * 0.16
                    width: parent.width * 0.68
                    height: parent.height * 1.3
                    rotation: -16
                    opacity: 0.10
                    color: "#ffffff"
                }

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.width: 1
                    border.color: "#ffffff"
                    opacity: 0.32
                }
            }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: Math.max(54, parent.width * 0.08)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    text: "FRUITIGER / XMB"
                    color: "#6990a6"
                    font.pixelSize: 13
                    font.letterSpacing: 3
                }
                Text {
                    text: "Добро пожаловать"
                    color: "#153448"
                    font.pixelSize: 34
                    font.weight: Font.Light
                }
                Text {
                    text: shell.categoryIndex === 0 && shell.searchQuery.length > 0
                        ? "ПОИСК: " + shell.searchQuery + "    Backspace очистить    Esc выход"
                        : "← → категория    ↑ ↓ выбор    Enter запуск    Печать — поиск"
                    color: "#6f91a3"
                    font.pixelSize: 13
                }
            }

            Row {
                id: categoryRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -84
                spacing: 48
                z: 2
                // The selected category stays in the optical center while the
                // complete strip glides underneath it.
                x: parent.width / 2 - shell.categoryIndex * 152 - 52
                Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                Repeater {
                    model: shell.categories
                    delegate: Item {
                        width: 104
                        height: 72

                        property bool selected: index === shell.categoryIndex
                        property int distance: Math.abs(index - shell.categoryIndex)
                        opacity: 1.0
                        scale: selected ? 1.08 : Math.max(0.74, 0.96 - distance * 0.07)
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        Column {
                            anchors.fill: parent
                            spacing: 4
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.glyph
                                color: selected ? modelData.tint : "#66899b"
                                font.pixelSize: 34
                                font.weight: Font.Light
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.title
                                color: "#31566b"
                                font.pixelSize: 11
                                font.letterSpacing: 1.2
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: { shell.selectCategory(index); content.forceActiveFocus() }
                        }
                    }
                }
            }

            // XMB-style vertical application rail. The selected item is placed
            // on the same axis as the selected category; the rest flow above
            // and below it.
            Item {
                id: railViewport
                x: categoryRow.x + shell.categoryIndex * 152 + 52 - width / 2
                y: categoryRow.y + categoryRow.height + 18
                    + (1 - shell.railReveal) * 20
                width: 280
                height: Math.max(0, parent.height - y)
                clip: true
                z: 4
                opacity: shell.railReveal
                scale: 0.92 + shell.railReveal * 0.08
                transformOrigin: Item.Top
                Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }

                Column {
                    id: appRail
                    y: -shell.itemIndex * 53
                    width: parent.width
                    spacing: 15
                    Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                Repeater {
                    model: shell.currentItems()
                    delegate: Item {
                            width: 280
                            height: 38
                            anchors.horizontalCenter: parent.horizontalCenter
                            opacity: 1.0
                            scale: index === shell.itemIndex ? 1.0 : 0.86
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 13

                                Text {
                                    text: modelData.glyph
                                    width: 28
                                    color: index === shell.itemIndex ? shell.currentCategory().tint : "#5b8192"
                                    font.pixelSize: index === shell.itemIndex ? 25 : 18
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Text {
                                    text: modelData.title
                                    color: index === shell.itemIndex ? "#163b50" : "#557587"
                                    font.pixelSize: index === shell.itemIndex ? 19 : 14
                                    font.weight: index === shell.itemIndex ? Font.Medium : Font.Normal
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    shell.itemIndex = index
                                    content.forceActiveFocus()
                                }
                                onDoubleClicked: shell.activate()
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: categoryRow.verticalCenter
                x: parent.width / 2 - width / 2
                width: 148
                height: 72
                radius: 36
                color: shell.currentCategory().tint + "18"
                border.width: 1
                border.color: shell.currentCategory().tint + "70"
                z: 0
                opacity: 0.8
                Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 34
                text: "CACHYOS  •  " + Qt.formatDateTime(new Date(), "ddd, d MMM   hh:mm")
                color: "#7795a4"
                font.pixelSize: 12
                font.letterSpacing: 1
            }
        }
    }
}
