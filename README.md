## Blogger Life Atelier №84 · 0.9.45-motion84

[Скачать APK](https://github.com/agressor9797-beep/Blogger-Life/releases/download/atelier-v0.9.45-motion84/Atelier-Motion-84.apk) · [Проект Godot и Blender](https://github.com/agressor9797-beep/Blogger-Life/releases/download/atelier-v0.9.45-motion84/Atelier-Motion-84-Source.zip)

- №82. Движение волос One.
- №83. Инерция складок юбки Muse.
- №84. Реакция рукавов и нижнего края Haze, Cloud и Pink Cozy на движение. Добавлена инерция капюшонов. Полной симуляции столкновений ткани нет.

**Отдельная тестовая установка** для ARM64 и ARMv7, OpenGL ES. com.bloggerlife.atelier.motion84.test, versionCode 84. Сохраните №81 до переноса прогресса. В старой версии откройте «Настройки → Перенос сохранения → Экспортировать», затем импортируйте код в №84.

Godot 4.5.1. Проверки ткани 27/27, зеркала 83/83, магазина Pink Cozy 27/27. Тест ткани повторён на ресурсах из APK. При выходе из теста Godot сообщил о 10 оставшихся ресурсах аудио Ogg. Подпись тестовая v2/v3, выравнивание 16 КиБ, индекс 875/875. На телефоне запуск и FPS не проверены.

Для сборки используйте project/project.godot и профиль AtelierMotion84. Перед установкой подпишите экспортированный APK собственным ключом. В архиве отсутствуют ключи и локальные настройки.

SHA-256 APK `aee52691b58feff60e8537fbb5a953e0d2bbb0319b8dbef8fbf23c5455ca5a13`
# Atelier Pink Cozy 79 — текущая тестовая сборка

[Описание, сборка и проверка](README-PINK-COZY79-RU.md). Основа One Android 78, новый комплект Pink Cozy Silhouette. Предыдущие записи README исторические.

---

# One · Ultra 73.2

[Модель Blender и исходники](blender/One/) · [Комплект для Godot](downloads/One-Ultra732.zip) · [Упаковка Fix 1](tools/packaging-ultra732-fix1/)

Проект с обновлённой One открывается в Godot 4.5.1 через project/project.godot. [Android APK · One](https://media.githubusercontent.com/media/agressor9797-beep/Blogger-Life/source/one-ultra73.2/downloads/Atelier-One-Ultra732.apk) · отдельная тестовая установка.

![One](blender/One/Preview/One-Godot.jpg)

---

# Atelier Ultra 73.2 — текущая тестовая версия

[Описание изменений, проверка и сборка](README-ULTRA732-RU.md). Предыдущие записи README ниже относятся к историческим версиям.

---

Тестовая версия **0.9.34-light68** для Android 8.0 и новее. Для установки скачайте [Light68.apk](https://media.githubusercontent.com/media/agressor9797-beep/Blogger-Life/atelier-v0.9.34-light68/downloads/Light68.apk). Приложение использует отдельный пакет и свои сохранения.

В сборку вошли изменения №64–68, включая материалы квартиры, причёски и одежду, освещение One и контактные тени. В архиве Source code находятся полные исходники Godot 4.5.1. Light68-Update.zip содержит накопительное обновление для №63 fix1 или №67, отчёт и сравнения.

Проверено в Godot под Linux. Подпись APK проверена, запуск и производительность на телефоне пока не проверялись. При выходе из сценария съёмки Godot сообщает о четырёх оставшихся ресурсах.

[Build 68](README68.md)

---

**Android Fix 1** · [Скачать APK](https://media.githubusercontent.com/media/agressor9797-beep/Blogger-Life/feature/serein-one63/downloads/Serein63.apk) · отдельная установка com.bloggerlife.atelier.sereinfix63.test. Для сборки используйте tools/build-serein.sh с переменными окружения из build-quality63.sh. Проверка индекса встроена.

# Atelier №63 · Serein

Откройте project/project.godot в Godot 4.5.1. Причёска «Серен» заменяет первый слот. [Blender и исходники](blender/Serein/) · [Описание](blender/Serein/README.txt). Содержимое Game уже перенесено в project. APK и контрольные суммы №63 относятся к исходной сборке до изменения волос.

![One](blender/Serein/Serein-Godot.jpg)
