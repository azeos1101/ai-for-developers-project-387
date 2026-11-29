# Запись на звонок — Календарь звонков (продолжение)

[![hexlet-check](https://github.com/azeos1101/ai-for-developers-project-387/actions/workflows/hexlet-check.yml/badge.svg)](https://github.com/azeos1101/ai-for-developers-project-387/actions)

Учебный проект Хекслета «Календарь звонков (продолжение)» — сервис бронирования времени по мотивам Cal.com, разработанный совместно с ИИ-агентом. В этом продолжении готовое приложение становится базой для автоматизации процесса разработки в GitHub: разбор обращений, спецификации и тикеты, pull request с ревью и регулярные задачи по расписанию.

- Программа: <https://ru.hexlet.io/programs/ai-for-developers>
- Референсный сценарий и экраны: <https://files.hexlet.app/a/2ipc5m>
- **Публичная ссылка (рабочий стенд из 1-го проекта):** <https://hexlet-ai-386.6411130.xyz>

> **Ограничение хранения данных:** типы встреч и брони хранятся только в памяти процесса. Перезапуск сервера или Docker-контейнера сбрасывает все данные.

## Продолжение 1-го проекта

Репозиторий продолжает «Календарь звонков» — исходный код перенесён из [`azeos1101/ai-for-developers-project-386`](https://github.com/azeos1101/ai-for-developers-project-386) (релиз [`v1.0.0`](https://github.com/azeos1101/ai-for-developers-project-386/releases/tag/v1.0.0)). Материалы 1-го проекта остаются в том трекере:

- карта решений: [#1](https://github.com/azeos1101/ai-for-developers-project-386/issues/1);
- спецификация бронирования: [#19](https://github.com/azeos1101/ai-for-developers-project-386/issues/19);
- тикеты реализации: #20–#32, деплой: [#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33).

Словарь терминов перенесён в [GLOSSARY.md](GLOSSARY.md), архитектурные решения — в [docs/adr/](docs/adr/); новые решения 2-го проекта добавляются туда же. Трекер 2-го проекта — GitHub Issues этого репозитория.

## Сценарий работы

Регистрации и авторизации нет — в сервисе один владелец и гости.

1. **Владелец создаёт тип встречи** на странице предстоящих событий (`/events`): задаёт `id` типа встречи, название, описание и длительность (кратно 30 мин, от 30 до 240).
2. **Гость открывает главную страницу** (`/`) и переходит на страницу записи (`/booking`).
3. **Гость выбирает тип встречи, дату и свободный слот** в окне на ближайшие 14 дней (для каждого дня показано число свободных слотов, в списке дня — статус каждого интервала).
4. **Гость подтверждает бронь** на экране подтверждения (`/booking/confirm`): указывает имя и электронную почту и нажимает «Подтвердить запись».
   - Если слот свободен, создаётся бронь (`201 Created`) и открывается экран успеха.
   - Если время уже занято (в том числе типом встречи другой длительности или одновременным запросом), сервер отвечает `409 Conflict`, а гость видит сообщение о конфликте с сохранением введённых полей.
5. **Владелец видит бронь** в общем списке предстоящих встреч всех типов на странице предстоящих событий (`/events`).

## Зафиксированные параметры и модель данных

- **Окно записи:** 14 календарных дней начиная с сегодняшнего; окно сдвигается со временем. Слот в прошлом занять нельзя.
- **Рабочие часы владельца:** 09:00–18:00 по часовому поясу **Europe/Moscow** (UTC+3).
- **Шаг доступных стартов:** 30 минут; слот должен целиком помещаться в рабочие часы.
- **Длительность слота:** совпадает с длительностью выбранного типа встречи.
- **Запрет пересечений:** интервалы двух броней не пересекаются, включая частичное наложение разных типов встреч (например, 60 мин в 10:00 и 30 мин в 10:30). Новая бронь может начинаться в момент окончания предыдущей.
- **Одновременные запросы:** проверка конфликта и создание брони выполняются атомарно под `Mutex` — создаётся ровно одна бронь, остальные запросы получают `409 Conflict`.

Словарь терминов — в [GLOSSARY.md](GLOSSARY.md), архитектурные решения — в [docs/adr/](docs/adr/).

```text
MeetingType: id, name, description, duration (минуты)
Booking:     id, meeting_type_id, name, email, date (YYYY-MM-DD),
             start (HH:MM), end (HH:MM), created_at
```

## Стек

- **Ruby + Sinatra** — JSON API и раздача собранного фронтенда из `frontend/dist`.
- **Хранение в памяти (`Store` + `Mutex`)** — без внешней базы данных; перезапуск процесса или контейнера очищает хранилище.
- **React (JSX) + Vite** — одностраничный интерфейс; в режиме разработки Vite проксирует `/api` на Sinatra.
- **TypeSpec → OpenAPI 3 → клиентский SDK и серверные заготовки** — контракт в `contract/main.tsp`, спецификация генерируется в `openapi/openapi.yaml`, клиент для фронтенда генерируется через `@hey-api/openapi-ts` в `frontend/src/sdk/`, серверные заготовки Sinatra — через OpenAPI Generator (`ruby-sinatra`) в `generated/ruby-sinatra/`.

## API и маршруты

| Метод | Маршрут | Описание |
|---|---|---|
| `GET` | `/api/health` | Проверка готовности (`{"status":"ok"}`) |
| `GET` | `/api/meeting-types` | Список типов встреч |
| `POST` | `/api/meeting-types` | Создание типа встречи (владелец) |
| `GET` | `/api/availability?date=&meeting_type_id=` | Слоты дня с признаком доступности |
| `GET` | `/api/availability/days?meeting_type_id=` | Число свободных слотов по всем дням окна |
| `GET` | `/api/bookings` | Предстоящие брони всех типов |
| `POST` | `/api/bookings` | Создание брони (`201` / `409` / `422`) |

Страницы: `/` (главная страница) → `/booking` (страница записи, `?type=` — выбор даты и слота) → `/booking/confirm` (экран подтверждения и экран успеха); `/events` (страница предстоящих событий и управление типами встреч).

## Установка и запуск

Версии всех инструментов зафиксированы в `mise.toml`.

```bash
git clone https://github.com/azeos1101/ai-for-developers-project-387.git
cd ai-for-developers-project-387
mise run install        # гемы, компилятор контракта, фронтенд, e2e и git-хуки
mise run build          # сборка фронтенда в frontend/dist
mise run run            # сервер на http://localhost:4567 (порт из PORT)
mise run dev            # Vite в режиме разработки с прокси /api на :4567
mise run setup          # загрузка демо-данных в запущенный сервер через API
mise run generate       # TypeSpec → OpenAPI → SDK и заготовки Sinatra (при смене контракта)
mise run check          # линтеры, rack-тесты, Playwright e2e, сверка SDK
mise run check:contract # Schemathesis: контрактный фаззинг запущенного сервера
mise run docker:smoke   # сборка Docker-образа и дымовая проверка
```

Проверка развёрнутого сервиса браузерным сценарием (Playwright не поднимает локальный сервер):

```bash
E2E_BASE_URL=https://hexlet-ai-386.6411130.xyz mise run test:e2e:remote
```

`make` дублирует основные команды (`make install`, `make generate`, `make run`, `make test`, `make lint`, `make check`).

## Деплой

**Публичная ссылка:** <https://hexlet-ai-386.6411130.xyz>  
Данные хранятся только в памяти процесса и **сбрасываются при перезапуске контейнера**.

Корневой `Dockerfile` собирает многоэтапный образ (`node:25.9.0-slim` → `ruby:3.3.11-slim`, только рабочие гемы, непривилегированный пользователь). При запуске контейнера приложение стартует автоматически и слушает `0.0.0.0:$PORT` (по умолчанию `8080`):

```bash
docker build -t hexlet-ai-387 .
docker run --rm -p 8080:8080 hexlet-ai-387
mise run docker:smoke
```

### Фактический хостинг: VPS в Docker (`deploy/`)

Сервис развёрнут на VPS через `deploy/compose.yaml`:

- контейнер `app` (`hexlet-ai-386:latest`, `restart: unless-stopped`, проверка `/api/health`);
- контейнер `caddy` (`caddy:2-alpine`, `deploy/Caddyfile`) с автоматическим HTTPS (Let's Encrypt) и перенаправлением HTTP → HTTPS.

Пошаговая инструкция запуска и обновления находится в [deploy/README.md](deploy/README.md).

### Render: подключение через MCP

По заданию предусмотрен выкат из корневого `Dockerfile` на Render через [Render MCP](https://render.com/docs/mcp-server) (бесплатный сервис засыпает после 15 минут простоя, поэтому первый ответ после паузы занимает больше времени).

Шаблон конфигурации без секретов лежит в [opencode.json](opencode.json) (`https://mcp.render.com/mcp`, ключ читается из `{env:RENDER_API_KEY}`). Порядок подключения:

1. Создайте API-ключ в личном кабинете Render (раздел настроек профиля → «API Keys»); файлы с реальными ключами в Git не добавляются.
2. Экспортируйте ключ в окружение: `export RENDER_API_KEY=<ключ>`.
3. В [opencode.json](opencode.json) переключите `"enabled": false` на `"enabled": true` у сервера `render`.
4. Альтернатива ключу — вход по OAuth командой `opencode mcp auth render` (данные сессии хранятся локально и в репозиторий не попадают).

После подключения попросите агента создать веб-сервис из корневого `Dockerfile` со стартом по переменной `PORT` и проверить `/api/health` и пользовательский сценарий по публичной ссылке.

## Автоматизация разработки (GitHub Actions)

Процесс разработки автоматизирует агент OpenCode: событие в репозитории запускает его внутри GitHub Actions, а ответ появляется комментарием от имени установленного на репозиторий **OpenCode GitHub App**. Прогоны смотрят во вкладке **[Actions](https://github.com/azeos1101/ai-for-developers-project-387/actions)**.

| Воркфлоу | Чем запускается | Назначение |
|---|---|---|
| [`check.yml`](.github/workflows/check.yml) | любой `push` и `pull_request` | проверки проекта: `mise run install` и `mise run check` (линтеры, rack-тесты, Playwright e2e, сверка сгенерированного) |
| [`release-please.yml`](.github/workflows/release-please.yml) | `push` в `master` | release-PR с changelog и версией по Conventional Commits; слияние создаёт тег релиза |
| [`opencode.yml`](.github/workflows/opencode.yml) | `issue_comment` и `pull_request_review_comment`, `types: [created]` | интерактивный агент: отвечает на команды доверенных участников в обсуждениях issue/PR и в построчных комментариях diff |
| [`opencode-triage.yml`](.github/workflows/opencode-triage.yml) | `issues`, `types: [opened]` | автотриаж входящих обращений: первичный разбор по скиллу `triage`, уточняющие вопросы и метка триажа; код не меняется, PR не открывается |

Отдельно работает служебный воркфлоу [`hexlet-check.yml`](.github/workflows/hexlet-check.yml) — автоматическая проверка Хекслета (сборка Docker-образа и ответ главной страницы) на каждый push/тег. Его нельзя редактировать, удалять и переименовывать.

### Интерактивный агент (`opencode.yml`)

- **События:** `issue_comment` (обсуждение issue или pull request) и `pull_request_review_comment` (комментарий к строке diff), только `types: [created]` — редактирование комментария агента не вызывает.
- **Фильтры в `if`:** комментарии ботов игнорируются (агент не отвечает на собственные сообщения); принимаются только доверенные авторы (`OWNER`, `MEMBER`, `COLLABORATOR`); `pull_request_review_comment` из чужого fork не запускается, поэтому недоверенные PR не получают доступ к ключу модели; работа начинается только при команде в тексте комментария.
- **Команды вызова (`mentions`, заданы явно):** `/opencode` и `/oc`. Пример: `/oc explain this issue`.
- **Модель:** `opencode/deepseek-v4.1-flash` (параметр `model` шага с агентом).
- **Авторизация:** OpenCode GitHub App + обмен OIDC-токена Actions на временный `OPENCODE_API_KEY` в OpenCode Console (шаг `Sign in to OpenCode`, эндпоинт `https://opencode.ai/console/auth/oauth/token`). Статического ключа провайдера нет ни в файлах репозитория, ни в Secrets — единственный секрет Actions это `OPENCODE_CLIENT_ID` (client id приложения). Агент работает правами GitHub App, поэтому `actions/checkout` выполнен с `persist-credentials: false`.
- **Права задания:** `contents: read`, `id-token: write` (OIDC-токен), `issues: write` (публикация спецификации и тикетов через `gh`), `pull-requests: read`; шаг с агентом получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
- **Ограничения:** `timeout-minutes: 20` у задания; `concurrency` — по одному прогону на номер issue/PR (`cancel-in-progress: false`). Остановка: **Cancel workflow** у текущего прогона, **Disable workflow** у будущих.
- **Настройки агента в репозитории:** `opencode.json` с `"permission": { "external_directory": "deny" }` (на раннере некому отвечать на запрос доступа к файлам вне репозитория, иначе прогон висит до тайм-аута), субагенты `.opencode/agents/`, скиллы Покока `.agents/skills/`, настройки трекера `docs/agents/`.
- **Результаты:** ответы агента — комментарии от имени приложения OpenCode, логи прогонов — во вкладке **Actions** репозитория.
- **Подтверждено демо шага 2:** в issue [#1](https://github.com/azeos1101/ai-for-developers-project-387/issues/1) агент ответил на команду ([прогон 46290655709](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290655709) — `success`), а прогон на собственный комментарий `opencode-agent` получил статус `skipped` ([46290699116](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290699116)) — агент не отвечает сам себе.

### Автотриаж обращений (`opencode-triage.yml`)

- **Событие:** `issues` с `types: [opened]` — разбираются только что созданные issue. Событие не содержит команды, поэтому инструкция разбора задана в `prompt` воркфлоу.
- **Назначение:** первичный разбор входящего обращения по правилам скилла `triage`: агент читает `AGENTS.md`, `GLOSSARY.md`, `docs/agents/triage-labels.md`, `docs/agents/issue-tracker.md` и `.agents/skills/triage/SKILL.md`, сверяет обращение с текущим кодом (`README.md`, `contract/main.tsp`, `lib/`, `frontend/src/`), задаёт уточняющие вопросы и выставляет метку `needs-info` или `needs-triage`. Код не меняется, PR не открывается — следующие шаги (`to-spec`, `to-tickets`) запускает человек командой `/oc`.
- **Фильтры в `if`:** обращения ботов игнорируются; принимаются только доверенные авторы (`OWNER`, `MEMBER`, `COLLABORATOR`); тикеты, подготовленные скиллами, пропускаются по меткам `ready-for-agent`, `ready-for-human`, `wontfix` — mapping меток зафиксирован в [docs/agents/triage-labels.md](docs/agents/triage-labels.md).
- **Модель:** `opencode/deepseek-v4.1-flash` — та же, что у интерактивного агента.
- **Авторизация:** тот же OIDC-обмен, что в `opencode.yml` (шаг `Sign in to OpenCode`, единственный секрет — `OPENCODE_CLIENT_ID`), статического ключа модели в файле нет; `actions/checkout` выполнен с `persist-credentials: false`.
- **Права задания:** `contents: read`, `id-token: write` (OIDC-токен), `issues: write` (правки меток триажа через `gh`), `pull-requests: read`; шаг с агентом получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
- **Ограничения:** `timeout-minutes: 15` у задания; `concurrency` — по одному прогону на номер issue (`cancel-in-progress: false`). Остановка: **Cancel workflow** у текущего прогона, **Disable workflow** у будущих.
- **Результаты:** комментарий-разбор от имени приложения OpenCode и метка триажа в issue; логи прогонов — во вкладке **Actions** репозитория.

---

<details>
<summary>Автоматические тесты Хекслета</summary>

Тесты запускаются на каждый коммит. За запуск отвечает файл `.github/workflows/hexlet-check.yml` — не удаляйте и не переименовывайте ни его, ни репозиторий.

</details>

## О Хекслете

[Хекслет](https://ru.hexlet.io/) — школа программирования: авторские программы обучения с практикой, поддержкой наставников и реальными проектами, которые остаются в резюме. Этот репозиторий — один из таких проектов.
