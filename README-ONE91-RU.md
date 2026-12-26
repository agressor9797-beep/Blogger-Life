# Сборка №91

Используйте Godot 4.5.1 и соответствующий шаблон экспорта Android. Рабочая папка игры находится в project. Команды для Linux из корня исходников

    godot --headless --path project --import
    godot --headless --path project --export-release AtelierOne91 "$PWD/unsigned.apk"
    zipalign -P 16 -f 4 unsigned.apk aligned.apk
    apksigner sign --ks YOUR_KEYSTORE --out Atelier-One-91.apk aligned.apk
    apksigner verify --verbose Atelier-One-91.apk

Используйте собственный ключ подписи. Нативный эксперимент из core/experimental-native оставлен отдельно, как в №90 GPU. Не переносите его в project. Исходная «Серен» и генератор обновлённой геометрии находятся в qa/one91/v2. В полном архиве сохранены оригиналы Blender предыдущих выпусков, обновлённая игровая причёска поставляется в project/data/studio/Silk.glb. Для запуска генератора из корня проекта

    python3 qa/one91/v2/groom.py qa/one91/v2/prev/Silk.glb project/data/studio/Silk.glb

Проверки, изображения и генератор карты контакта находятся в qa/one91. В инструкциях к тестам относительные пути portrait и v2 отсчитываются от qa/one91. Для свежего запуска и повторного входа выполните обе команды в одном отдельном каталоге сохранений

    export XDG_DATA_HOME="$PWD/qa-user" ATELIER_TEST=1
    godot --headless --path project -s "$PWD/qa/one91/boot91.gd"
    godot --headless --path project -s "$PWD/qa/one91/boot91.gd" -- --resume-fixture

При завершении процесса тестирования Godot сообщает о некоторых оставшихся ресурсах, как и в №90. Проверки игрового состояния выполняются до завершения процесса.
