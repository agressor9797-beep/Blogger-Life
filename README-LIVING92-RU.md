# Living One · №92

Изменения к Blogger Life Atelier №91, исходная ревизия 54585636e1f5d4ca6540e6265772395958ce9847. Перенесите содержимое project и qa поверх одноимённых каталогов этой ревизии или примените патч Living92.patch из корня репозитория. Достаточно одного способа.

В редакторе нажмите рядом с лицом слева или справа. В квартире сначала разверните камеру к лицу персонажа. Во время стояния One переводит взгляд, затем слегка поворачивает голову и плечи. Мимика меняется от короткого удивления к улыбке и спокойному выражению. Ходьба, телефон и жест у волос сохраняют приоритет. Жестами камеры и джойстиком можно пользоваться как раньше.

Сценарии переноса веса и дыхания теперь идут с разным ритмом. Сохранились прежние модель, скелет, одежда и решатель постановки стоп. В глазах используются смещения в шейдере лица и движение век. Дополнительных моделей и источников света нет.

## Сборка

Godot 4.5.1, Android ARM64 и ARMv7. Пакет com.bloggerlife.atelier.one91.test сохранён для обновления №91 при совпадении ключа подписи. Версия 0.9.53-living92, код 96. Ключ в исходники не включён.

    godot --headless --path project --import
    godot --headless --path project --export-release AtelierLiving92 "$PWD/unsigned.apk"
    zipalign -P 16 -f 4 unsigned.apk aligned.apk
    apksigner sign --ks YOUR_KEYSTORE --out Atelier-Living-92.apk aligned.apk
    apksigner verify --verbose Atelier-Living-92.apk

## Проверки

Запустите команды из корня проекта в отдельном пустом каталоге данных пользователя.

    export ATELIER_TEST=1 XDG_DATA_HOME="$(mktemp -d)"
    godot --headless --path project -s "$PWD/qa/living92/boot92.gd"
    godot --headless --path project -s "$PWD/qa/living92/boot92.gd" -- --resume-fixture
    godot --headless --path project -s "$PWD/qa/living92/motion.gd" -- --legacy55

Проверки первого и повторного запуска основаны на qa/one91/boot91.gd. Включены эмуляция касаний через Viewport, проверка поворота камеры, загрузки квартиры и сохранения. В тесте движения расчётный шаг соответствует 24, 30 и 60 кадрам в секунду. Это не измерение производительности телефона. При закрытии тестов Godot сообщает о ресурсах, остающихся в использовании.

Ролик с двумя заданными касаниями в портретной сцене записан в Godot на Linux в режиме Compatibility со скрытым интерфейсом. Для смены плана время позы сбрасывается. Воспроизведение кадров требует графического окружения.

    export OUT="$PWD/frames"
    mkdir -p "$OUT"
    godot --path project --audio-driver Dummy --resolution 480x640 --fixed-fps 24 -s "$PWD/qa/living92/demo.gd" -- --legacy55
    ffmpeg -framerate 24 -i 'frames/%03d.jpg' -c:v libx264 -pix_fmt yuv420p -crf 16 -movflags +faststart Living-One-92.mp4
