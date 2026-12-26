# Atelier Ultra 73.2 Fix 1: установочный вариант
Эта сборка включает игру Ultra 73.2 без изменения игровой логики или графики. Не обновляет и не удаляет 73.1/73.2; у новой установки свои настройки/сохранения. Перенос возможен через штатный игровой код переноса, если он ранее сохранён.

Вместо извлечения сжатых нативных библиотек Android загружает оригинальные библиотеки прямо из APK. Они несжатые, страницы APK выровнены по 16 КиБ, установка только во внутреннее хранилище. ARM64/ARMv7, Android 8+, API 35, OpenGL ES 3, без сети. Сигнатуры APK v1/v2/v3. Добавлен отсутствовавший ресурс тематической иконки в соответствии с официальной схемой Godot; сведения о сборке и authority провайдеров обновлены. Никаких изменений моделей, игровых скриптов, анимаций, шейдеров или нативного движка. Два файла проекта APK изменены только ради идентификаторов и контрольной суммы этой записи: project.binary, assets.sparsepck.

Версия 0.9.39-ultra73.2-fix1, code 77, пакет com.bloggerlife.atelier.ultra732fix.test. Это альтернативная упаковка, а не утверждение о доказанной причине исходного отказа Infinix.

## Исходники и воспроизведение
Полные исходники самой игры (точный архив, не автоматически созданный архив тега):
https://github.com/agressor9797-beep/Blogger-Life/releases/download/atelier-v0.9.39-ultra73.2/Atelier-Ultra-73.2-Source.zip
SHA-256: 5a56e7a860ee0407544be99f9672750e5498ca62d4f708e455380ab881451a07

Базовая сборка:
https://github.com/agressor9797-beep/Blogger-Life/releases/download/atelier-v0.9.39-ultra73.2/Atelier-Ultra-73.2-Test.apk
SHA-256: 0ac3a99940c2ebf353ad173c9d28e677f5fd4d32a7b7afbbbb3174592475dbfb

Требуются Python 3, Android Build Tools 35.0.0, JDK и собственный тестовый keystore. Публичный архив не содержит и не должен содержать закрытый ключ или пароль. Для создания устанавливаемого APK из официально опубликованной базы:

    python3 build_fix1.py Atelier-Ultra-73.2-Test.apk unsigned.apk
    "$BT/zipalign" -P 16 -f 4 unsigned.apk aligned.apk
    "$BT/apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --min-sdk-version 24 --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --out Atelier-Ultra-73.2-Fix1.apk aligned.apk
    "$BT/apksigner" verify --min-sdk-version 23 --verbose Atelier-Ultra-73.2-Fix1.apk
    "$BT/zipalign" -P 16 -c 4 Atelier-Ultra-73.2-Fix1.apk
    "$BT/aapt2" dump badging Atelier-Ultra-73.2-Fix1.apk
    "$BT/aapt2" dump resources Atelier-Ultra-73.2-Fix1.apk >/dev/null
    python3 verify_sparse.py Atelier-Ultra-73.2-Fix1.apk

Для пересборки самой игры используйте версию Godot 4.5.1 и build-ultra732.sh из исходного ZIP, затем передайте полученный APK build_fix1.py с флагом --local-rebuild. Подписывать только своим ключом; у собственной сборки будет другая подпись, она не обновит уже установленную подписанную другим ключом.

Опубликованный Fix 1 SHA-256: 2364f05962eac9f4265dddaf31e1bbf089bbea473496b6e7cffa7d070f4934ca. Размер 245002750 байт. Публичный SHA-256 сертификата тестовой подписи: 0b1b348ff47225f5dae49c7876046569ad8a73f4fe03cd45980cc6932598ff50.

Рецепт исправления реализует официальный ресурс Godot из https://github.com/godotengine/godot/blob/4.5.1-stable/platform/android/java/lib/res/mipmap-anydpi-v26/themed_icon.xml .
