# Frutiger Aero Desktop — передача проекта

Персональный desktop rice для CachyOS/niri с Quickshell shell, HyprFM и интерфейсом
в духе PSP XMB. README сохраняет контекст, чтобы продолжить работу на другом ПК.

**Состояние на 29 декабря 2026:** исходные конфиги сохранены. Quickshell preview
собран и показывал установленные приложения, окна и IPC-состояние. Shell включает
заготовки для PipeWire/MPRIS, NetworkManager, Bluetooth, уведомлений, tray,
clipboard, яркости, звуков, polkit и питания. Он **не установлен в активную сессию**:
niri пока запускает Noctalia. Не считать текущий preview завершённым rice.

## Что согласовано с пользователем

- Современный, ностальгический Frutiger Aero: вода, небо, аква-стекло, блики,
  плавные волны; текст и рабочие окна остаются читаемыми.
- niri, Quickshell и кастомный shell; HyprFM также кастомизировать.
- Keyboard first, логика PSP XMB: категории ←/→, пункты ↑/↓; полноэкранный центр,
  компактная рабочая панель.
- День/ночь переключается автоматически; начальное расписание 07:00–19:00
  редактируемое, с ручным выбором светлой или тёмной темы.
- Русский интерфейс; печать сразу ищет. Super+Space остаётся запасным способом
  открыть центр.
- Сохранить Super+Enter → Alacritty, Super+B → Firefox, Super+E → HyprFM,
  Super+O → Obsidian; niri навигацию окнами через стрелки и hjkl.
- Полная оболочка: поиск, приложения, окна, медиа, сеть/Bluetooth, звук/яркость,
  уведомления, tray, clipboard, блокировка, сон и питание.
- Набор оригинальных звуков интерфейса и входа.
- Вести работу Git-коммитами. GitHub цель дана пользователем как
  `github.com/karimv507/frutiger-aero-dotfiles`; адрес пока не доступен через API.

Спецификация: [.plans/frutiger-aero-spec.md](.plans/frutiger-aero-spec.md).
Визуальная основа: [docs/design.md](docs/design.md).
Инвентаризация: [docs/environment.md](docs/environment.md).
Хронология: [docs/progress.md](docs/progress.md).

## Исходный компьютер

- CachyOS Linux (Arch), Wayland, niri 26.04, билд `8ed0da4`.
- Quickshell 0.3.2; HyprFM Qt6 Git build `r667.g9ca78fd-1`.
- Экран eDP-1, 1920×1080, 120.035 Гц, scale 1. Noto Sans установлен.
- Сейчас из niri стартует Noctalia. Она также обслуживает медиаклавиши,
  микрофон, яркость, launcher, блокировку, session menu и polkit.
- Из команд доступны `qs`, `niri`, `hyprfm`, `keyd`, `wpctl`, `wl-paste`,
  `wl-copy`, `nmcli`, `bluetoothctl`, `nmtui`, `grim`, `systemctl`.
- Активен системный `keyd`; в `/etc/keyd/default.conf` сейчас `rightcontrol = up`.
  Сохранить эту функцию при добавлении одиночного Super.
- Проверенная исходная команда `niri validate` завершилась успешно.
- На целевом ПК повторно проверь версии/API, доступные сервисы и права.

## Состав проекта

- `shell/shell.qml` — Quickshell root, IPC, фон, панель, XMB, OSD и toast.
- `shell/Aero.qml` — состояние, desktop entries, окна, события niri, PipeWire,
  MPRIS, NetworkManager/Bluetooth, notifications, sound и actions.
- `shell/XmbView.qml` — полноэкранная навигация; `StatusBar.qml` — панель;
  `AuthDialog.qml` — polkit. Остальные файлы — фон, glass и controls.
- `shell/assets` и `shell/scripts` — относительные symlinks на `assets/` и
  `scripts/`, необходимые для локального запуска из дерева репозитория.
- `assets/icons/*.svg`; `assets/sounds/*.wav` — шесть коротких сгенерированных
  звуков; `scripts/bridge.py` — локальные настройки, темы, backlight, clipboard,
  блокировка; `scripts/aeroctl` — команды shell/IPC.
- `config/niri`, `config/alacritty`, `config/hyprfm` — рабочие копии исходных
  настроек. Там пока есть ссылки/настройки Noctalia; не считать их готовой темой.
- `baseline/config/zen/chrome/` — выбранные файлы существующего Zen Browser:
  `userChrome.css`, `userContent.css` и `assets/wallpaper.jpg`. Это CSS прототипа
  Frutiger Aero и нужный ему фон новой вкладки; профиль целиком не копировался.
- `baseline/config/` — архивные копии выбранных исходников и старого
  `fruitiger-xmb` прототипа; это не финальный дизайн.
- `.local/` намеренно исключена из Git: частный backup path, receipts Sound,
  подписанные ссылки, исходные `.dat`, логи, PID, скриншоты и preview.

## Preview

```sh
qs -p "$PWD/shell"
```

Проверка IPC:

```sh
qs -p shell ipc call shell state
qs -p shell ipc call shell open settings
qs -p shell ipc call shell open network
qs -p shell ipc call shell theme auto
qs -p shell ipc call shell toggle
```

Для просмотра без применения системной темы:

```sh
AERO_PREVIEW=1 qs -p "$PWD/shell"
```

Preview в отдельном Quickshell открывает XMB сразу. Рабочий режим и его
взаимодействие с niri включаются только после подготовки install/autostart.

## Что ещё сделать

1. Перепроверить позицию списка в свежем preview после последней правки. Снимок
   до правки был обрезан слева; привязка изменена, свежая визуальная проверка ещё
   не выполнена.
2. Убедиться, что QML preview не имеет оставшихся warnings/errors. Пройти
   клавиатурные сценарии: XMB, поиск, окно, приложение, длинные названия,
   пустые списки, диалоги, фокус, закрытие.
3. Реализовать одиночное Super через установленный keyd с tap-action на XMB.
   Проверить синтаксис текущей версии; сохранить `rightcontrol = up` и обычные
   Super-комбинации. Пока резервный запуск — Super+Space.
4. Подготовить пользовательский systemd unit или безопасный niri autostart для
   `quickshell -c aero-xmb`. Unit ещё не создан, активный niri config не заменён.
5. Сделать переносимую установку. Для приложения нужны QML, `assets/`, `scripts/`
   и `shell/` symlinks. `Aero.qml` ищет `shell/scripts/bridge.py`.
6. Написать `aero-light.toml` и `aero-dark.toml` для установленного HyprFM и
   тему Alacritty. Текущий Alacritty импортирует `noctalia.toml`.
7. Перевести niri colors/rules/autostart и GTK theme на новые настройки; удалить
   только правила Noctalia, сохранив пользовательские настройки/горячие клавиши.
   Убедиться, что каждое прежнее действие Noctalia по-прежнему доступно.
8. Добавить idempotent install/update/rollback с backup target-компонентов.
   `bridge.py` применяет desktop theme только при наличии
   `~/.config/aero-xmb/installed`.
9. Настроить звук входа (`AERO_LOGIN_SOUND=1`) — сейчас сигнал opt-in и в сессии
   не настроен. Подключить `errorSound` к ошибкам; проверить громкость и очередь.
   Подтвердить, что clipboard watcher надёжно пропускает sensitive selection.
10. Проверить реальные системные действия, уведомления/tray, power, Wi-Fi PSK,
    Bluetooth, brightness, запуск/повторный вход, логи и idle-нагрузку.
11. Обновлять `docs/progress.md` и коммитить каждый значимый этап. После этого
    закрепить установку и откат в README.

## Резервная копия и приватность

На первом компьютере полный архив находится только локально:

`/home/discotemple/.local/state/ricing-backups/20261227-235022/desktop-configs.tar.gz`

SHA-256: `d5a41bd216b0830dfe4a806b9669d2c34fe83417cd6a4c3769b022fb22a8db22`.
Он содержит пользовательские локальные настройки и поэтому не опубликован.
Выбранный версионный baseline есть в `baseline/config/`. История HyprFM,
clipboard и другие личные данные в Git не входят.

Clipboard DB для новой оболочки локальна: `~/.local/state/aero-xmb/clipboard.sqlite`,
до 50 строк по 256 KiB; можно отключить/очистить. Не добавлять в Git токены,
пароли, полные receipts Sound или закрытые подписанные ссылки.

Для Zen Browser на новом ПК скопировать содержимое
`baseline/config/zen/chrome/` в каталог `chrome/` активного профиля Zen. В
`about:config` включить `toolkit.legacyUserProfileCustomizations.stylesheets = true`,
затем перезапустить браузер. Не переносить `prefs.js` или весь профиль: туда
попадают идентификаторы профиля и пользовательские данные.

## Git и GitHub

Текущая `main` начиналась с коммита `ab82e575` (baseline и спецификация).
Проверенный локальный `origin` указывает на
`https://github.com/KarimV705/frutiger-aero-dotfiles.git`; существующий public
remote `main` совпадает с исходным коммитом. Однако пользователь указал
`karimv507`, и именно этот URL в момент проверки отвечал 404. Это два различных
имени владельца. Не пушить в `KarimV705`, пока пользователь не подтвердит, что
это правильный аккаунт, или не пришлёт исправленный URL.

После подтверждения remote проверить его `git ls-remote --heads origin`, затем
выполнить обычный `git push -u origin main` без force. На другом ПК продолжить
с README, `.plans/frutiger-aero-spec.md`, `docs/design.md` и `docs/progress.md`.

## Проверки и границы текущего состояния

- Исходная проверка `niri validate` до изменений прошла.
- Quickshell preview запускался из каталога проекта; IPC state сообщил 114
  desktop entries и 2 workspace на исходном компьютере.
- Исходный скриншот preview хранится только на первом ПК. После его создания
  изменили позицию XMB-списка и локаль даты; конечного скриншота пока нет.
- Новые niri/keyd/HyprFM/Alacritty settings ещё не применялись. Shell не запускается
  при входе и не обработан авторизацией текущего desktop.
- Wi-Fi пароль, power actions, смена темы, clipboard privacy, Sound при входе,
  перезапуск, нагрузка и миграция обязанностей Noctalia пока не проверены end to end.
- Публикация новых коммитов ожидает уточнения GitHub username/URL.
