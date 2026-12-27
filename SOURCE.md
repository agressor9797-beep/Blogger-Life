# Blogger Life Atelier 95 · Aster

В Godot 4.5.1 откройте project/project.godot и дождитесь импорта. Для Windows x64 установите шаблоны экспорта той же версии. После создания каталога build используйте пресет AtelierWindows95. В Bash из корня архива можно выполнить

    mkdir -p build
    godot --headless --path project --import
    godot --headless --path project --export-release AtelierWindows95 ../build/BloggerLife.exe

Проект содержит все игровые ресурсы. Сцена One с исходным скелетом сохранена в project/data/one95.scn. В project лежат игровые сетки AsterTop.res и AsterShort.res, а также aster.gd и aster.gdshader. Текстуры ткани находятся в project/data/fabric_pbr. В Aster-One.blend есть две редактируемые детали и скрытый скелет с циклом ходьбы. Материалы в Blender служат для предпросмотра, финальная окраска работает в Godot.

В каталоге art находятся программы генерации для Blender 4.3.2 и привязки для Godot. Для повторной генерации в отдельной копии архива

    export D="$PWD"
    mkdir -p src
    blender --background --threads 2 --python-exit-code 1 --python art/cut.py
    blender --background --threads 2 --python-exit-code 1 --python art/rig.py
    godot --headless --path project -s "$D/art/fit.gd"

Сгенерированные игровые сетки появятся в src. Перед заменой проверьте посадку на One. Исходные данные тела и рига входят в архив.

База — atelier-v0.9.55-one94, коммит 39c3019047a738583bb84f617a77045eac9302ea. В Windows-архиве сохранён исполняемый модуль №94. Игровые данные переупакованы без выведенных из игры вещей. Для проверки воспроизводимости в tools входят программы выделения сцены и сборки пакета из опубликованного PCK №94. Для запуска pack.py из корня копии архива подготовьте папку mod с изменёнными файлами из project по списку tools/modified.txt. Укажите оригинальный PCK аргументом. Для обычной разработки достаточно проекта Godot.

Тест qa/pc95.gd создаёт и меняет тестовые сохранения. Запускайте только в отдельном профиле. Пример для Linux с Bash и Godot 4.5.1

    export XDG_DATA_HOME="$(mktemp -d)" ATELIER_TEST=1
    godot --headless --main-pack build/BloggerLife.pck -s "$PWD/qa/pc95.gd" -- --fresh-fixture
    godot --headless --main-pack build/BloggerLife.pck -s "$PWD/qa/pc95.gd" -- --resume-fixture

Для теста миграции используйте отдельную копию тестового профиля Fix One из №94 и LEGACY=1 при повторном запуске. Журнал может сообщить об оставшихся аудиоресурсах Ogg при завершении без графики, как и в №94.
