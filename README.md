# Band Desk

Flutter Web-приложение для управления музыкальной группой. В Band Desk пять
каталогов: состав группы, альбомы, треки, концерты и фирменный мерч.

## Возможности

- поиск, комбинированные фильтры и сортировка;
- пагинация по 10, 25 или 50 записей;
- параметры отбора сохраняются в URL;
- логическое и физическое удаление, восстановление записей;
- множественный выбор и удаление;
- адаптивный интерфейс: таблицы на широком экране и карточки на узком;
- карточки записей с переходами к связанным сущностям;
- общие формы создания и редактирования с проверкой полей;
- загрузка данных и полный CRUD через REST API и Dio;
- состояния загрузки, пустого результата и сетевой ошибки с повтором;
- демо-режим (`USE_DEMO_DATA`) для публикации без живого API.

## Запуск

```bash
flutter pub get
node mock-server.js --port 8080 --origin http://localhost:5555
```

Во втором терминале:

```bash
flutter run -d chrome --web-port=5555 \
  --dart-define=API_BASE_URL=http://localhost:8080/api
```

Проверка сервера: <http://localhost:8080/api/__health>.

## Сборка и публикация

```bash
# обычная релизная сборка
flutter build web --release \
  --dart-define=API_BASE_URL=http://localhost:8080/api

# публикация в подкаталоге (GitHub Pages)
flutter build web --release \
  --base-href /122/ \
  --dart-define=USE_DEMO_DATA=true \
  --dart-define=API_BASE_URL=https://example.invalid/api
cp build/web/index.html build/web/404.html

# сравнение с WebAssembly
flutter build web --release --wasm \
  --dart-define=USE_DEMO_DATA=true
```

Опубликованная версия: https://oxotnichek.github.io/122/

Автосборка и публикация настроены в `.github/workflows/deploy-pages.yml`.

### Сравнение размеров сборки

| Вариант | Итоговый каталог `build/web` | Основной бандл |
| --- | ---: | ---: |
| `flutter build web --release` | ~40.4 МБ | `main.dart.js` ≈ 2.78 МБ |
| `flutter build web --release --wasm` | ~42.8 МБ | `main.dart.wasm` ≈ 2.34 МБ + JS fallback ≈ 2.78 МБ |

После оптимизации (удалены неиспользуемые пакеты `provider` / `shared_preferences` / `cupertino_icons` и мёртвые экраны) tree-shaking иконок уменьшил `MaterialIcons-Regular.otf` с ~1.6 МБ до ~3.5 КБ.

На GitHub Pages приложение собирается с `USE_DEMO_DATA=true`, потому что Pages отдаёт HTTPS, а локальный mock-API по HTTP браузер блокирует как mixed content. Для SPA-маршрутов копируется `404.html` ← `index.html`.

## Проверка

```bash
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
flutter build web --release
```
