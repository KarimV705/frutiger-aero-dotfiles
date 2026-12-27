# Fruitiger XMB для Quickshell

Запуск:

```bash
qs -c fruitiger-xmb
```

Навигация: `← →` — категория, `↑ ↓` — пункт, `Enter` — запуск, `Esc` — выход.

Чтобы открыть лаунчер сочетанием клавиш в Niri, добавьте в `~/.config/niri/config.kdl`:

```kdl
binds {
    Mod+Space { spawn "qs" "-c" "fruitiger-xmb"; }
}
```

Команды приложений находятся в начале `shell.qml` в массиве `categories`. Если у вас другой терминал или файловый менеджер, замените только значения `command`.
