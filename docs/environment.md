# Исходное окружение

- CachyOS (Arch), Wayland, сессия niri.
- niri 26.04 (8ed0da4); Quickshell 0.3.2; HyprFM r667.g9ca78fd.
- Экран eDP-1: 1920×1080, 120.035 Гц, масштаб 1.
- Активная оболочка: Noctalia. Запускается из niri/cfg/autostart.kdl.
- Существующий прототип Quickshell: fruitiger-xmb, сохранён в baseline.
- В niri уже есть blur; фактический установленный конфиг успешно проходит niri validate.
- Медиаклавиши, яркость, блокировка, launcher и питание сейчас зависят от Noctalia.
- Текущие сочетания: Super+Enter Alacritty, Super+B Firefox, Super+E HyprFM,
  Super+O Obsidian, Super+Space launcher; навигация окнами стрелками и hjkl.
- Полная локальная копия выбранных конфигов включает историю HyprFM, dconf,
  службы пользователя и пользовательские скрипты. Эти личные данные не включены в Git.

## Источники реализации

- Quickshell: https://quickshell.org/docs/
- Примеры niri/Quickshell: https://github.com/imiric/quickshell-niri
- Установленный HyprFM: https://github.com/soyeb-jim285/hyprfm
- Niri: https://github.com/YaLTeR/niri

API проверять по установленным версиям и локальным qmltypes; другие проекты
с названием HyprFM могут использовать GTK и несовместимый формат настроек.
