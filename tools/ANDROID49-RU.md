# Android, отдельный тест №49

Godot `4.5.1.stable.official`, официальный комплект export templates 4.5.1, JDK 21, Android SDK Platform 35 и Android Build Tools 35.0.0. Готовый APK использует отдельный пакет `com.bloggerlife.atelier.optimization49`, версию `0.9.15-optimization-test` (код `49`), ландшафтный режим и ARM64 + ARMv7. Минимум Android 7.0 (API 24), OpenGL ES 3.0; не запрашивает сетевые разрешения. Игра не заменяет публичную сборку №48, не меняет её данные и автоматически не переносит сохранения. Новый рабочий профиль можно заполнить в редакторе.

## Повторить сборку

В Godot один раз укажите пути SDK/JDK и установите совпадающие export templates. Используйте отдельное тестовое хранилище ключей. Не храните его и пароль рядом с исходниками или в `export_credentials.cfg`. Обновление поверх №49 возможно лишь с тем же пакетом и ключом; на локальной отдельной подписи при необходимости создайте иной уникальный пакет.

```sh
export GODOT=/path/to/godot-4.5.1
export ANDROID_HOME=/path/to/sdk
export KEYSTORE=/private/path/test-keystore.p12
export KEY_ALIAS=optimization49
export KS_PASS_FILE=/private/path/password-file
export OUT_DIR=/path/to/outputs
./tools/build-optimization49.sh .
./tools/check-packed49.sh "$OUT_DIR/Atelier-Optimization-49.apk"
python3 tools/apk-profile49.py /path/to/48.apk "$OUT_DIR/Atelier-Optimization-49.apk"
```

Скрипт выпустит `Atelier-Optimization-49.apk` на официальном шаблоне, выровняет (`zipalign -P 16`) и подпишет внешним ключом. Экспорт прерывается при ошибках Godot, даже если движок завершился с кодом 0. Второй скрипт распакует опубликованный формат пакета и запустит его ресурсы в чистом профиле Godot, проверит запуск, кнопку «Квартира», управление двумя касаниями, отсутствие бега, смену света и возврат в редактор. Это не физический тест Android. Сравнение размеров APK — только анализ состава архива; размер сжатого ресурса сам по себе не является показателем FPS или использования памяти.

Исходные записи зачтены ACCAD / Ohio State University (CC BY 3.0). Удалённые пять производных клипов бега хранятся для истории в `handoff49/archive-running48/data`, но не экспортируются в APK; игры их не загружают. Минимально точная переносимая сборка использует этот ZIP как рабочую директорию, а не произвольную смесь файлов из разных версий.
