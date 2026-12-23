# One · Ultra 73.2

Открыть One-Studio.blend в Blender 4.3.2. Игровые файлы уже в project/data. Подробности и ограничения в README.txt. Журналы тестов в Checks.

Повторная сборка из каталога Source требует Python с NumPy, Pillow и SciPy, а также SciPy в Python Blender. Выходные файлы создаются в new.

```sh
python3 refine.py
python3 verify.py
blender -b -t 2 -P master.py
blender -b new/One-Studio.blend -t 2 -P fix.py
blender -b new/One-Studio.blend -t 2 -P fit.py
blender -b new/One-Studio.blend -t 2 -P posecheck.py
```

Скрипт game.gd предназначен для запуска через Godot 4.5.1 с --path для project, -s с абсолютным путём к скрипту и -- --legacy55. Используйте отдельный тестовый профиль.
