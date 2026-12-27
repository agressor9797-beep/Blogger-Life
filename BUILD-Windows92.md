# Сборка для Windows x64

Для обновления исходников №92 скопируйте каталоги project и qa поверх одноимённых каталогов исходников или примените патч Windows92.patch из корня репозитория. Базовый коммит 2eae4b907418e90d184233429d60be60614fb279.

Установите Godot 4.5.1 и официальные шаблоны экспорта той же версии. Выполните в корне исходников в Bash

    mkdir -p build
    godot --headless --path project --import
    godot --headless --path project --export-release AtelierWindows92 "$PWD/build/BloggerLife.exe"

Для проверки игрового пакета на Linux используйте пустой каталог данных и оба запуска в одном сеансе

    export ATELIER_TEST=1 XDG_DATA_HOME="$(mktemp -d)"
    godot --headless --main-pack "$PWD/build/BloggerLife.pck" -s "$PWD/qa/windows92/pc92.gd"
    godot --headless --main-pack "$PWD/build/BloggerLife.pck" -s "$PWD/qa/windows92/pc92.gd" -- --resume-fixture

При упаковке положите EXE и PCK в один каталог. Включите README-Windows92.md, ASSET-LICENSES.md, лицензии и файлы атрибуции из project. EXE использует оригинальный шаблон windows_release_x86_64.exe без дополнительной подписи и редактирования ресурсов.
