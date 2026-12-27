# Сборка №93 · Windows

Базовая ветка ПК №92 — source/0.9.53-windows92, ревизия f08bd46bd399db22afc68972ff4ea9117029b68d. Для обновления используйте файлы из архива изменений с заменой либо примените Forward93.patch в корне этой ревизии.

В Godot 4.5.1 с официальными шаблонами экспорта откройте project/project.godot. Профиль экспорта называется AtelierWindows93. Пример команд для Bash

    mkdir -p build/BloggerLife
    godot --headless --path project --import
    godot --headless --path project --export-release AtelierWindows93 "$PWD/build/BloggerLife/BloggerLife.exe"
    python3 qa/windows93/verify.py build/BloggerLife/BloggerLife.pck
    cp tools/windows93/BloggerLife-OpenGL.cmd build/BloggerLife/
    cp README-Forward93-RU.md build/BloggerLife/README-RU.txt
    mkdir -p build/BloggerLife/Credits
    cp -R licenses ASSET-LICENSES.md project/*.txt build/BloggerLife/Credits/
    (cd build && zip -r Blogger-Life-Atelier-93-Windows-x64.zip BloggerLife)

## Тестирование

Первые два теста пишут фиктивное сохранение в отдельное хранилище. Графический тест требует дисплея. Для рендеров нужен чистый каталог пользовательских данных на каждый проход.

    export ATELIER_TEST=1 XDG_DATA_HOME="$(mktemp -d)"
    export PACK="$PWD/build/BloggerLife/BloggerLife.pck"
    godot --headless --main-pack "$PACK" -s "$PWD/qa/windows93/pc93.gd"
    godot --headless --main-pack "$PACK" -s "$PWD/qa/windows93/pc93.gd" -- --resume-fixture
    for mode in forward_plus gl_compatibility; do
      export OUT="$PWD/$mode" XDG_DATA_HOME="$(mktemp -d)"
      mkdir -p "$OUT"
      godot --main-pack "$PACK" --rendering-method "$mode" --audio-driver Dummy --resolution 854x480 --fixed-fps 30 -s "$PWD/qa/windows93/scenes.gd"
    done

scenes.gd фиксирует позу и устанавливает тестовое время суток. Игровая камера повёрнута к персонажу, интерфейс квартиры скрыт. Проверка не измеряет FPS. При завершении процесса тестирования Godot сообщает о некоторых ресурсах в использовании, как и в №92.
