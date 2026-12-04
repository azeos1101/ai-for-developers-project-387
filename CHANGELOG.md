# Changelog

## [1.1.0](https://github.com/azeos1101/ai-for-developers-project-387/compare/v1.0.0...v1.1.0) (2026-12-01)


### Features

* вынести повторяющиеся сценарии репозитория в проектные скиллы ([379e554](https://github.com/azeos1101/ai-for-developers-project-387/commit/379e554b5efb9bbd8295de2c510f41baac2a32ea))
* добавить кастомных агентов OpenCode с разделением прав (reader, coder) ([58793b4](https://github.com/azeos1101/ai-for-developers-project-387/commit/58793b4ca7eec584cd8a25c84eb623d2d160ff53))
* добавить метрики /api/metrics и внешние сигналы в регулярный аудит ([d64f724](https://github.com/azeos1101/ai-for-developers-project-387/commit/d64f724ad00c03a4f764f210feff6ad47eb5cb50))
* классифицировать регрессии и отсутствие данных в регулярном аудите ([097f0ca](https://github.com/azeos1101/ai-for-developers-project-387/commit/097f0ca5e3c64aae083644877b5eb9d45cdfd6fc))
* тема и заметка в карточке предстоящих событий ([#6](https://github.com/azeos1101/ai-for-developers-project-387/issues/6)) ([732f93b](https://github.com/azeos1101/ai-for-developers-project-387/commit/732f93bad48ff63bdb062215686731a0d8acab6b))
* тема и заметка в контракте и API брони ([#4](https://github.com/azeos1101/ai-for-developers-project-387/issues/4)) ([07653bd](https://github.com/azeos1101/ai-for-developers-project-387/commit/07653bd35518a55f82c3b32c7dba7b24240c9b4e))
* тема и заметка на экране подтверждения и успеха ([#5](https://github.com/azeos1101/ai-for-developers-project-387/issues/5)) ([cfeaa65](https://github.com/azeos1101/ai-for-developers-project-387/commit/cfeaa65b1ca8110e1df2808632a385f0208f072d))
* тема разговора и заметка гостя в брони ([#2](https://github.com/azeos1101/ai-for-developers-project-387/issues/2)) ([f0a0ef2](https://github.com/azeos1101/ai-for-developers-project-387/commit/f0a0ef2d8a704d54286d42f993a3bf95796194ce))


### Bug Fixes

* включить include-hidden-files для выгрузки артефакта аудита ([0e7decb](https://github.com/azeos1101/ai-for-developers-project-387/commit/0e7decb903cc8a82740e73fd3dc5eb4730622c27))
* выдать pull-requests: write джобе report для комментария в PR ([601f901](https://github.com/azeos1101/ai-for-developers-project-387/commit/601f90176267fa769e800cd44e9fbb51097596d9))
* запускать rackup напрямую через exec в Playwright без зависаний пайпа ([630056a](https://github.com/azeos1101/ai-for-developers-project-387/commit/630056a08caf35821d09956f5af48b5d6f332cd8))
* передать -R в gh для budget/report и увеличить таймаут opencode ([74e86c3](https://github.com/azeos1101/ai-for-developers-project-387/commit/74e86c39384ab541a6d18b99ba3b593f1d173be2))
* поднять контраст оранжевых кнопок до 4.5:1 ([#9](https://github.com/azeos1101/ai-for-developers-project-387/issues/9)) ([8a4d83f](https://github.com/azeos1101/ai-for-developers-project-387/commit/8a4d83fa7e826707c06c7445482e37f9bdbf5989))
* показывать ошибки лимитов темы и заметки ([#5](https://github.com/azeos1101/ai-for-developers-project-387/issues/5)) ([6f4413e](https://github.com/azeos1101/ai-for-developers-project-387/commit/6f4413ec751b168caac4c5c854535c011153d21b))
* убрать гонку переключения месяца в openDay для e2e-тестов календаря ([820093a](https://github.com/azeos1101/ai-for-developers-project-387/commit/820093a0cc0c3aaab0878060b402c107dc5e4ad9))

## 1.0.0 (2026-11-29)


### Features

* e2e сценарий гостя и владельца против развёрнутого сервиса по E2E_BASE_URL ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([5ecd1ba](https://github.com/azeos1101/ai-for-developers-project-386/commit/5ecd1bae39416f7dd771800b5333bffeff5ec417))
* GET /api/availability — сетка стартов дня по общим правилам окна ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([f5a168f](https://github.com/azeos1101/ai-for-developers-project-386/commit/f5a168faba37dbf812100a1526e12b0978465f22))
* GET /api/availability/days — счётчики свободных слотов по дням окна ([#23](https://github.com/azeos1101/ai-for-developers-project-386/issues/23)) ([1130332](https://github.com/azeos1101/ai-for-developers-project-386/commit/113033224e992819f5ac5b189e057a3e069700f5))
* GET /api/bookings — пустое хранилище отвечает пустым массивом ([#27](https://github.com/azeos1101/ai-for-developers-project-386/issues/27)) ([1c08b0e](https://github.com/azeos1101/ai-for-developers-project-386/commit/1c08b0edfe59391e7d2900f87b3f67781fac16e8))
* GET /api/bookings отдаёт только брони со стартом строго позже текущего момента ([#27](https://github.com/azeos1101/ai-for-developers-project-386/issues/27)) ([4607686](https://github.com/azeos1101/ai-for-developers-project-386/commit/460768669633c57c4ef7b80ad78af92fcf2751c7))
* GET /api/bookings сортирует брони по дате и началу по возрастанию ([#27](https://github.com/azeos1101/ai-for-developers-project-386/issues/27)) ([91f7a59](https://github.com/azeos1101/ai-for-developers-project-386/commit/91f7a5954ca4180b3bb195113ad10ec55917f39b))
* mise run check:contract — Schemathesis-фаззинг запущенного сервера по OpenAPI ([#30](https://github.com/azeos1101/ai-for-developers-project-386/issues/30)) ([09306a5](https://github.com/azeos1101/ai-for-developers-project-386/commit/09306a515857e9d99b08d2ed7d6b121d2a8864e7))
* mise run setup — демо-данные через API запущенного сервера ([#29](https://github.com/azeos1101/ai-for-developers-project-386/issues/29)) ([ba8cc3d](https://github.com/azeos1101/ai-for-developers-project-386/commit/ba8cc3d29fc672824a9eedd88d51f92af8a621ee))
* SPA-страницы на react-router — главная, заглушка страницы записи и «Страница не найдена» со светлой темой ([29285b7](https://github.com/azeos1101/ai-for-developers-project-386/commit/29285b7c670e4253971b39177241883451ae675a))
* workflow release-please для релизных PR по Conventional Commits ([#31](https://github.com/azeos1101/ai-for-developers-project-386/issues/31)) ([ed5c983](https://github.com/azeos1101/ai-for-developers-project-386/commit/ed5c98369b77930ce6c6ec93e4562938b6be4926))
* атомарная проверка пересечения и запись брони — 409 conflict ([#26](https://github.com/azeos1101/ai-for-developers-project-386/issues/26)) ([5be954b](https://github.com/azeos1101/ai-for-developers-project-386/commit/5be954bf6b47f453aeed978a583c53ad5b13df05))
* баннер конфликта на экране подтверждения при 409 ([#26](https://github.com/azeos1101/ai-for-developers-project-386/issues/26)) ([cf8c322](https://github.com/azeos1101/ai-for-developers-project-386/commit/cf8c322db1123bc7b5622f8bfc9435a560dc25a9))
* брони в Store и POST /api/bookings — 201 с полным телом ([#25](https://github.com/azeos1101/ai-for-developers-project-386/issues/25)) ([dd06ca0](https://github.com/azeos1101/ai-for-developers-project-386/commit/dd06ca03b771799a50afc987abd16a5ad6f44fde))
* генерация клиентского SDK из OpenAPI (@hey-api/openapi-ts) ([abe5e7e](https://github.com/azeos1101/ai-for-developers-project-386/commit/abe5e7e915f2999e7664331573b8d532e18a9b9f))
* генерация серверных заготовок Sinatra через OpenAPI Generator ([678daac](https://github.com/azeos1101/ai-for-developers-project-386/commit/678daac1a4809b47a22bc76c3fdcc1c2c056da4f))
* глобальная шапка со ссылками «Записаться» и «Предстоящие события» на всех маршрутах ([#28](https://github.com/azeos1101/ai-for-developers-project-386/issues/28)) ([4af9d80](https://github.com/azeos1101/ai-for-developers-project-386/commit/4af9d8089bd64dc053e1575776c4c7399f1a4cf7))
* деплой на VPS с Caddy в Docker и авто-HTTPS ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([185a5b2](https://github.com/azeos1101/ai-for-developers-project-386/commit/185a5b2297cb1d4fa8cecb6867cdcc9876f5c2ab))
* динамический document.title по маршруту через общую карту и эффект ([#28](https://github.com/azeos1101/ai-for-developers-project-386/issues/28)) ([c7f9ba5](https://github.com/azeos1101/ai-for-developers-project-386/commit/c7f9ba55a99f2d0213a4f29ad209e808a711772a))
* доступность стартов сегодняшнего дня в GET /api/availability ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([a8ff935](https://github.com/azeos1101/ai-for-developers-project-386/commit/a8ff935172a69f534a2c640ea57e68aaab881f39))
* занятые слоты в обоих эндпоинтах доступности — пересечение с бронью ([#25](https://github.com/azeos1101/ai-for-developers-project-386/issues/25)) ([544d09f](https://github.com/azeos1101/ai-for-developers-project-386/commit/544d09f6e8d94fd27767ed1cc7b6e5dc0d7015e4))
* календарь окна со счётчиками свободных слотов на странице записи ([#23](https://github.com/azeos1101/ai-for-developers-project-386/issues/23)) ([f01a444](https://github.com/azeos1101/ai-for-developers-project-386/commit/f01a444c6cc4443b0aeb75eb789d5fba047fd0e5))
* каркас Sinatra-приложения и дымовой тест ([a91d955](https://github.com/azeos1101/ai-for-developers-project-386/commit/a91d9558500b3c697b1ded14d6ed0ba6c02d4384))
* каркас фронтенда на React + Vite с oxlint ([30c42c9](https://github.com/azeos1101/ai-for-developers-project-386/commit/30c42c95443fd45f03001bcfe0e3f7cd76a7a8cf))
* контракт — согласованный текст [#15](https://github.com/azeos1101/ai-for-developers-project-386/issues/15), slug-id, /api/availability/days, multipleOf 30 ([#21](https://github.com/azeos1101/ai-for-developers-project-386/issues/21)) ([87b41bb](https://github.com/azeos1101/ai-for-developers-project-386/commit/87b41bbf09a193d9db02c5292d6e93f36dcd5c5d))
* конфигурация MCP Render для OpenCode без секретов ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([0140e36](https://github.com/azeos1101/ai-for-developers-project-386/commit/0140e3687d72da7c4be8456c88c347ee3f4c4fe9))
* матрица отказов 404/422 для GET /api/availability ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([4b3357b](https://github.com/azeos1101/ai-for-developers-project-386/commit/4b3357bdbdea72527c1c4affe06fe0a5622e1ecd))
* многоэтапный Dockerfile и дымовая проверка docker:smoke ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([e2a91e7](https://github.com/azeos1101/ai-for-developers-project-386/commit/e2a91e71529514d71119545c1390889dacae0f45))
* название типа на странице записи — ссылка выбора с доступным именем ([#32](https://github.com/azeos1101/ai-for-developers-project-386/issues/32)) ([c0a5567](https://github.com/azeos1101/ai-for-developers-project-386/commit/c0a5567af6890539c3aab6926c9b1b19405b038d))
* отдача SPA по catch-all, 404 JSON по ApiError для неизвестных /api/* и порт из переменной PORT ([5aedc31](https://github.com/azeos1101/ai-for-developers-project-386/commit/5aedc31701a3a8b025004cdee86ecb4be53302bb))
* перегенерация OpenAPI и SDK из согласованного контракта ([#21](https://github.com/azeos1101/ai-for-developers-project-386/issues/21)) ([2795198](https://github.com/azeos1101/ai-for-developers-project-386/commit/279519840a6534ad628d461a78001fde10172351))
* подпись часового пояса МСК и читаемый формат слота в списке владельца ([30dbe7e](https://github.com/azeos1101/ai-for-developers-project-386/commit/30dbe7e9b3ba232e369de4f43f691f1762ed6a90))
* сервер отдаёт список типов встреч через use-case и хранилище в памяти ([#21](https://github.com/azeos1101/ai-for-developers-project-386/issues/21)) ([740eea6](https://github.com/azeos1101/ai-for-developers-project-386/commit/740eea6502666a162c27e14defd31c72d9d37ea8))
* слоты дня, колонка информации и «Продолжить» на странице записи ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([b8f0d3a](https://github.com/azeos1101/ai-for-developers-project-386/commit/b8f0d3a3ab1cd13a1833b037c0181f8cde48a783))
* страница записи показывает типы встреч через сгенерированный SDK ([#21](https://github.com/azeos1101/ai-for-developers-project-386/issues/21)) ([a7d9c07](https://github.com/azeos1101/ai-for-developers-project-386/commit/a7d9c072a8b01ad8bc771d53d40dccf79b28303b))
* страница предстоящих событий — форма создания типа и список типов через SDK ([#22](https://github.com/azeos1101/ai-for-developers-project-386/issues/22)) ([0154c7f](https://github.com/azeos1101/ai-for-developers-project-386/commit/0154c7f6ffdb2c52a0e05af19f8109b66a245a9e))
* страница предстоящих событий показывает карточки броней из API ([#27](https://github.com/azeos1101/ai-for-developers-project-386/issues/27)) ([fd1c1f0](https://github.com/azeos1101/ai-for-developers-project-386/commit/fd1c1f07c01db2b9653da329a8148399fdb691da))
* файлы выката на VPS — compose, Caddyfile и инструкция ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([072ceb4](https://github.com/azeos1101/ai-for-developers-project-386/commit/072ceb40954a50e846cef6f65df22d08ae9eca9a))
* экраны подтверждения и успеха — бронь свободного слота через SDK ([#25](https://github.com/azeos1101/ai-for-developers-project-386/issues/25)) ([09a0970](https://github.com/azeos1101/ai-for-developers-project-386/commit/09a097021a230cdcd32b39516b4fcd522b1102da))


### Bug Fixes

* health в контракте, сборка фронтенда в check, актуальный стек в README ([ab8b114](https://github.com/azeos1101/ai-for-developers-project-386/commit/ab8b114c93a1d8a94e402d8c84fb36541ab73209))
* RACK_ENV=production в runtime-образе — 403 Host not permitted за обратным прокси ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([335119f](https://github.com/azeos1101/ai-for-developers-project-386/commit/335119faec1ea81d217945626efc1110bec89343))
* дата строго в формате контракта YYYY-MM-DD — отказ для 20261122 и 2026326 ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([35419f7](https://github.com/azeos1101/ai-for-developers-project-386/commit/35419f7cb37b4e1dd030ec7f16ff26ae6e8af411))
* известный путь API и необъявленный метод — 405 с Allow, а не 404 ([#30](https://github.com/azeos1101/ai-for-developers-project-386/issues/30)) ([d79cf44](https://github.com/azeos1101/ai-for-developers-project-386/commit/d79cf44bf603e8d70cf57fb1375799c7a00344ae))
* клиентские проверки формы создания типа ([#22](https://github.com/azeos1101/ai-for-developers-project-386/issues/22)) ([be8a179](https://github.com/azeos1101/ai-for-developers-project-386/commit/be8a179766c0d55922883f6a5ddd894b48957711))
* контракт — паттерны даты и времени допускают несуществующие значения ([#30](https://github.com/azeos1101/ai-for-developers-project-386/issues/30)) ([7734390](https://github.com/azeos1101/ai-for-developers-project-386/commit/77343905e3c8f74e8e855f5cf40017b0061ab8a8))
* конфиг и manifest release-please ([#31](https://github.com/azeos1101/ai-for-developers-project-386/issues/31)) ([0ab4bec](https://github.com/azeos1101/ai-for-developers-project-386/commit/0ab4bec28bf06f2e53cdf4c026bf8a95f270ead4))
* старт слота только :00/:30 — сетка отклоняет 09:60 и 09:90 ([#24](https://github.com/azeos1101/ai-for-developers-project-386/issues/24)) ([0ce3b40](https://github.com/azeos1101/ai-for-developers-project-386/commit/0ce3b404980e643fb6212b49ccfaf5d09831c766))
* удалённый e2e берёт первый день окна со свободными слотами вместо фиксированного +2 ([#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33)) ([a09e8b3](https://github.com/azeos1101/ai-for-developers-project-386/commit/a09e8b35d2c17d7ea01f8c7ff38a5c461128e55d))
* фаззер — ждём 422 от операций с временными правилами контракта ([#30](https://github.com/azeos1101/ai-for-developers-project-386/issues/30)) ([da1a0f3](https://github.com/azeos1101/ai-for-developers-project-386/commit/da1a0f38c7c49171e042d5a1326f2b4f0f0a1b7e))
