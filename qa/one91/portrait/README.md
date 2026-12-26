# Blogger Life Atelier · One · графика персонажа №91

Локальное обновление для №90 GPU или №91 Hair 2.1. Скопируйте содержимое project поверх соответствующей папки полных исходников. Сохраните имеющийся Silk.glb.import. Откройте проект в Godot 4.5.1, дождитесь импорта и выполните обычный экспорт для Android. Проект использует исходные текстуры №90. В архив входят изменённые файлы и тесты. Предыдущий пакет волос для установки не требуется.

## Что обновлено

Шейдер one.gdshader смягчает освещение кожи, уменьшает яркость румянца и уточняет тени вокруг глаз. Рисунок радужки, маленький блик, ресницы и брови рассчитываются в шейдере по исходным координатам лица. Силуэт лица, скелет, настройки фигуры и морфы сохранены.

При движении распущенных волос «Серен» и «Волны» шесть точек передают положение передних и задних прядей шейдерам кожи и верхней одежды. Это приближённое затемнение в месте контакта. Карта wardrobe91.res хранит близость поверхности тела к восьми предметам в исходной позе. Слои включаются по видимости shirt, Noir, Cloud, Haze, Rider, PinkCozyHoodie, Luna, shorts. Для других вещей отдельные слои не запекались. На крайних пропорциях и в сложных позах совпадение с краем ткани может быть неполным.

## Проверка

Получены кадры в Godot 4.5.1 Compatibility на Linux с Mesa llvmpipe. База проверки использует скрипты и шейдеры №90 с локальными ресурсами №85 и правками №91. Сцены One, Silk до обновления, Waves, kit и starter совпадали с импортированными ресурсами из APK №90 побайтово. Число вызовов отрисовки в контрольных кадрах совпало, но вычислительная нагрузка шейдеров изменилась. Скорость и компиляция на Android не проверялись.

Из каталога над полным проектом с этим обновлением

    export ATELIER_TEST=1 XDG_DATA_HOME="$PWD/testdata" OUT="$PWD/frames" LOOKS=face,blue,half,blink,deep,side,shirt,pink,bun
    mkdir -p "$OUT"
    godot --headless --path project -s "$PWD/portrait/wardrobe.gd" -- --legacy56
    godot --headless --path project -s "$PWD/portrait/wardrobe.gd" -- --legacy56 --script85
    godot --headless --path project -s "$PWD/project/verify.gd" -- --legacy56
    godot --path project --resolution 756x800 --audio-driver Dummy --fixed-fps 30 -s "$PWD/portrait/qa.gd" -- --legacy56

## Повторное запекание

Карта привязана к порядку 21 995 вершин базового тела. При замене геометрии или порядка вершин обновите её. При изменении количества вершин также исправьте проверку в bind_shadows91. Генератору нужны Python 3, NumPy и SciPy. Для текущей модели готовый ресурс уже включён.

    export OUT="$PWD/scan"
    mkdir -p "$OUT"
    godot --headless --path project -s "$PWD/portrait/scan.gd" -- --legacy56
    python3 portrait/bake.py "$OUT"
    godot --headless --path project -s "$PWD/portrait/save.gd" -- --legacy56

Файлы v2/groom.py и v2/prev/Silk.glb позволяют восстановить геометрию «Серен» командой python3 v2/groom.py v2/prev/Silk.glb project/data/studio/Silk.glb.
