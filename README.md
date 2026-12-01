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
| `GET` | `/api/metrics` | Снимок метрик для мониторинга и аудита (счётчики с запуска процесса + состояние хранилища) |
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
| [`check.yml`](.github/workflows/check.yml) | любой `push` и `pull_request` | проверки проекта: `mise run install` и `mise run check` (линтеры, rack-тесты, Playwright e2e, сверка сгенерированного); для `pull_request` — дополнительная джоба `browser-verify`: браузерные сценарии Playwright (с trace) на точном `head.sha` автора с артефактом `browser-verify-<sha>` |
| [`release-please.yml`](.github/workflows/release-please.yml) | `push` в `master` | release-PR с changelog и версией по Conventional Commits; слияние создаёт тег релиза |
| [`opencode.yml`](.github/workflows/opencode.yml) | `issue_comment` и `pull_request_review_comment`, `types: [created]` | интерактивный агент: отвечает на команды `/opencode` и `/oc` доверенных участников в обсуждениях issue/PR и в построчных комментариях diff, общие задачи и скиллы; общий с `opencode-fix.yml` бюджет `MAX_PR_RUNS=3` запусков на PR проверяется до вызова модели, отказ публикует джоба `report` без модели |
| [`opencode-explain.yml`](.github/workflows/opencode-explain.yml) | `issue_comment` и `pull_request_review_comment`, `types: [created]` | сценарий `/explain`: read-only разбор и объяснения — кастомный агент `reader` читает код/diff/issue и объясняет причины и архитектуру, файлы не меняет, коммитов и PR нет; минимальные read-only права, без `mise` и `GH_TOKEN` с записью, бюджет PR не расходует |
| [`opencode-fix.yml`](.github/workflows/opencode-fix.yml) | `issue_comment` и `pull_request_review_comment`, `types: [created]` | сценарий `/fix`: точечные правки кода по комментарию — кастомный агент `coder`: сначала падающий тест (TDD), при смене API contract-first (`contract/main.tsp` + `mise run generate`), обязателен `mise run check`; общий с `opencode.yml` бюджет PR и группа `concurrency`, отказ публикует своя джоба `report` |
| [`opencode-triage.yml`](.github/workflows/opencode-triage.yml) | `issues`, `types: [opened]` | автотриаж входящих обращений: первичный разбор по скиллу `triage`, уточняющие вопросы и метка триажа; код не меняется, PR не открывается |
| [`opencode-review.yml`](.github/workflows/opencode-review.yml) | `pull_request`, `types: [opened, synchronize, reopened, ready_for_review]` | независимое авторевью: обычный OpenCode CLI с агентом `review` сверяет diff с критериями [REVIEW.md](REVIEW.md), спецификацией и тикетами по ссылкам PR; текст публикуется отдельным шагом `gh pr comment`. Тайм-аут, отмена устаревшего ревью, код не меняется |
| [`opencode-audit.yml`](.github/workflows/opencode-audit.yml) | `schedule` (`17 6 * * *`, `timezone: Europe/Moscow`) и `workflow_dispatch` (`mode: live` / `training` / `unavailable`) | регулярный аудит стенда: сбор отчёта по `APP_URL`, детерминированная классификация `lib/audit_classifier.rb` (пять исходов: `no_data` / `clean` / `existing_open` / `regression` / `new_finding`), агент по классификации создаёт **один** issue по главной находке с дедупликацией по `[audit:<id>]`; регрессия ссылается на прежний issue и исправляющий PR, `no_data` — на непроверенные открытые задачи; отчёт — артефакт прогона, вывод агента — в шаге Summary |

Критерии ревью календаря звонков — в [REVIEW.md](REVIEW.md) (воркфлоу авторевью передаёт их агенту в промпте), шаблон заполнения PR — в [.github/pull_request_template.md](.github/pull_request_template.md) (связанные задачи, проверки, оценка риска, способ отката).

Отдельно работает служебный воркфлоу [`hexlet-check.yml`](.github/workflows/hexlet-check.yml) — автоматическая проверка Хекслета (сборка Docker-образа и ответ главной страницы) на каждый push/тег. Его нельзя редактировать, удалять и переименовывать.

### Безопасность и надёжность агентных воркфлоу

Эти свойства закреплены автотестом [`test/workflows_security_test.rb`](test/workflows_security_test.rb).

- **Происхождение ветки PR проверяется до авторизации OpenCode.** Все три интерактивных воркфлоу (`opencode.yml`, `opencode-fix.yml`, `opencode-explain.yml`) покрывают **оба** канала команд — `issue_comment` (обсуждение issue/PR) и `pull_request_review_comment` (комментарий к строке diff): до `actions/checkout` и до шага `Sign in to OpenCode` берётся head-ветка PR через `gh api "repos/$GITHUB_REPOSITORY/pulls/$TARGET_NUMBER"`. Если `head.repo.full_name` отличается от репозитория (PR из чужого или удалённого fork), агент не запускается: в `opencode.yml` и `opencode-fix.yml` шаг `budget` пишет `blocked=true`, `failure_reason=fork_pr`, `used_attempts=0`, ограничивается `::warning::` и `exit 0`, из-за чего `checkout`, `Sign in to OpenCode`, `mise` и `Run OpenCode` пропускаются; в `opencode-explain.yml` для этого стоит отдельный шаг `Check PR origin (before OpenCode auth)` (`id: origin`), а `checkout`, `Sign in to OpenCode` и `Run OpenCode` получают `if: steps.origin.outputs.allowed == 'true'`. **OIDC-ключ модели не запрашивается вовсе**, и чужой fork не расходует бюджет PR. Чтение PR идёт без подавления ошибок: сбой API роняет шаг (в пишущих воркфлоу отчёт классифицирует это как `infra`), модель не вызывается — fail-closed. Джоба `report` по `if:` не публикует отчёт при `failure_reason == 'fork_pr'` — отказ по политике происхождения это не сбой, достаточно `::warning::` в логах. `head_sha` пишется в outputs сразу после чтения PR, поэтому отчёты не теряют Head SHA.
- **Публикация сессий OpenCode отключена.** Ни в одном сценарии нет публичных ссылок на сессию (`opncd.ai/s/…`) — сессии с логом и выводом агента остаются приватными. Политика задана на двух уровнях: `"share": "disabled"` в [`opencode.json`](opencode.json) (действует на все запуски `opencode` CLI, включая `opencode-review.yml`, который вызывает `opencode run` напрямую) и `share: false` в блоке `with:` каждого шага пяти воркфлоу на действии `anomalyco/opencode/github@latest` (`opencode.yml`, `opencode-explain.yml`, `opencode-fix.yml`, `opencode-triage.yml`, `opencode-audit.yml`).
- **Чтение истории Actions — fail-closed.** Шаг `budget` в `opencode.yml` и `opencode-fix.yml` читает `gh api --paginate …/actions/workflows/…/runs` строго под `set -euo pipefail`: фоллбэков вида `|| runs=""` и «пустой ответ = 0» больше нет — при любой ошибке API или `jq` шаг падает, `checkout`/`Sign in to OpenCode`/`mise`/`Run OpenCode` не запускаются и **модель не вызывается**. Исход шага прокидывается в outputs (`budget_outcome`) и в env джобы `report` (`BUDGET_OUTCOME`), где наряду с `auth_outcome` и `mise_outcome` классифицируется как `infra`. При исчерпанном бюджете (`попытки ≥ MAX_PR_RUNS`) сохранён прежний формат отчёта: `reason=limit_exhausted`, «Бюджет PR», `Head SHA`, ссылка «Логи прогона» и `exit 1` — прогон явно красный.
- **Защита ветки `master`** (Settings → Branches → Branch protection): мерж только при зелёных обязательных проверках CI `check` и `browser-verify`; `strict: true` — ветка PR обязана быть актуальной относительно `master` перед мержем; force-push и удаление ветки запрещены; `enforce_admins: true` — правила действуют и на администраторов. Мержит PR всегда человек: агентным воркфлоу `gh pr merge` запрещён (`coder` — явным `deny`).

### Интерактивный агент (`opencode.yml`)

- **События:** `issue_comment` (обсуждение issue или pull request) и `pull_request_review_comment` (комментарий к строке diff), только `types: [created]` — редактирование комментария агента не вызывает.
- **Фильтры в `if`:** комментарии ботов игнорируются (агент не отвечает на собственные сообщения); принимаются только доверенные авторы (`OWNER`, `MEMBER`, `COLLABORATOR`); `pull_request_review_comment` из чужого fork не запускается, поэтому недоверенные PR не получают доступ к ключу модели; работа начинается только при команде в тексте комментария. Происхождение ветки PR проверяется и **до авторизации OpenCode** в обоих каналах (`issue_comment` и `pull_request_review_comment`): шаг `budget` до `checkout` и `Sign in to OpenCode` читает `head.repo.full_name` через `gh api repos/…/pulls/<номер>`, чужой fork даёт `blocked=true` и `failure_reason=fork_pr` без запроса OIDC-ключа модели (подробнее — подраздел «Безопасность и надёжность агентных воркфлоу» выше).
- **Команды вызова (`mentions`, заданы явно):** `/opencode` и `/oc`. Пример: `/oc explain this issue`. Для точных сценариев заведены отдельные команды и воркфлоу — `/explain` и `/fix`, см. ниже.
- **Модель:** `opencode/deepseek-v4.1-flash` (параметр `model` шага с агентом).
- **Авторизация:** OpenCode GitHub App + обмен OIDC-токена Actions на временный `OPENCODE_API_KEY` в OpenCode Console (шаг `Sign in to OpenCode`, эндпоинт `https://opencode.ai/console/auth/oauth/token`). Статического ключа провайдера нет ни в файлах репозитория, ни в Secrets — единственный секрет Actions это `OPENCODE_CLIENT_ID` (client id приложения). Агент работает правами GitHub App, поэтому `actions/checkout` выполнен с `persist-credentials: false`.
- **Права задания:** `contents: read`, `id-token: write` (OIDC-токен), `issues: write` (публикация спецификации и тикетов через `gh`), `pull-requests: read`, `actions: read` (чтение истории прогонов для счёта бюджета PR); шаг с агентом получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
- **Бюджет запусков на PR (проверяется до вызова модели):** константа `MAX_PR_RUNS=3` задана в `env` воркфлоу и **обща с `opencode-fix.yml`** — чередование `/oc` и `/fix` на одном PR лимит не обходит. Шаг `budget` (идёт первым — до OIDC, mise и агента) для целей-PR сначала проверяет происхождение ветки (`gh api repos/…/pulls/<номер>`, чужой fork → `blocked=true`/`failure_reason=fork_pr` без отчёта `report` и без запроса ключа модели), затем считает допущенные попытки по истории прогонов обоих пишущих воркфлоу через Actions API: имена прогонов формируются `run-name` (`opencode #<номер> …` и `opencode-fix #<номер> …`), сумма `run_attempt` по всем незавершённым-не-пропущенным прогонам + `run_attempt − 1` текущего учитывает обычные запуски, падения, отмены, таймауты и **Re-run**; чтение истории строгое, под `set -euo pipefail` без подавления ошибок — сбой API или `jq` роняет шаг, модель не вызывается (fail-closed, исход `budget_outcome` → `reason=infra` в отчёте). Источник счётчика токен агента переписать не может. При `попытки ≥ 3` все шаги с моделью пропускаются, а отдельная джоба `report` публикует в issue/PR отчёт «нужен человек» с причиной `limit_exhausted`, счётчиком, head SHA и ссылкой на логи и завершает прогон ошибкой. Для обычных issues (не PR) бюджет не блокирует запуск.
- **Причины завершения (отчёт джобы `report`, без модели):** `limit_exhausted` — исчерпан бюджет; `timeout` — шаг агента (`timeout-minutes: 35` при `40` у джобы) или джоба сняты по таймауту; `infra` — сбой чтения PR и истории Actions до вызова модели, авторизации OpenCode, mise или подготовки; `agent_failed` — прочая ошибка агента. `report` срабатывает только при blocked или неуспехе джобы `opencode` (при `success` и `skipped` пропускается, `failure_reason=fork_pr` отчёта не получает), комментарий публикует `gh issue comment -R` правами `GITHUB_TOKEN`, автоматического цикла исправлений нет.
- **Ограничения:** `timeout-minutes: 40` у задания агента (шаг с моделью — 35); `concurrency` — по одному прогону на номер issue/PR (`cancel-in-progress: false`). Остановка: **Cancel workflow** у текущего прогона, **Disable workflow** у будущих.
- **Настройки агента в репозитории:** `opencode.json` с `"permission": { "external_directory": "deny" }` (на раннере некому отвечать на запрос доступа к файлам вне репозитория, иначе прогон висит до тайм-аута) и `"share": "disabled"` (сессии OpenCode не публикуются, публичных ссылок `opncd.ai/s/…` нет; в шагах Action — `share: false`), субагенты `.opencode/agents/`, скиллы Покока `.agents/skills/`, настройки трекера `docs/agents/`.
- **Результаты:** ответы агента — комментарии от имени приложения OpenCode, логи прогонов — во вкладке **Actions** репозитория.
- **Подтверждено демо шага 2:** в issue [#1](https://github.com/azeos1101/ai-for-developers-project-387/issues/1) агент ответил на команду ([прогон 46290655709](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290655709) — `success`), а прогон на собственный комментарий `opencode-agent` получил статус `skipped` ([46290699116](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290699116)) — агент не отвечает сам себе.

### Воркфлоу точных сценариев (`opencode-explain.yml`, `opencode-fix.yml`)

Общая команда разделена со сценариями по назначениям: у каждой команды свой воркфлоу со своими `mentions`, prompt, правами и отношением к бюджету правок PR — `if` отсекает события других команд, ботов, недоверенных авторов и комментарии к diff из чужих fork.

| Команда (`mentions`) | Воркфлоу | Что делает | Права задания | Бюджет PR `MAX_PR_RUNS=3` |
|---|---|---|---|---|
| `/opencode`, `/oc` | `opencode.yml` | общие задачи и скиллы (`to-spec`, `to-tickets`, `implement-spec`), правки кода и pull request | `contents: read`, `id-token: write`, `issues: write`, `pull-requests: read`, `actions: read`; шаг агента получает `GH_TOKEN` | расходуется (общий счёт с `/fix`) |
| `/explain` | `opencode-explain.yml` | кастомный агент `reader` (`.opencode/agents/reader.md`): read-only разбор и объяснения — читает код/diff/issue, объясняет причины и архитектуру; файлы не меняет, коммитов и PR не делает | минимальные read-only: `contents: read`, `id-token: write`, `issues: read`, `pull-requests: read`; без `GH_TOKEN` с правами записи и без `jdx/mise-action` | **не** расходуется |
| `/fix` | `opencode-fix.yml` | кастомный агент `coder` (`.opencode/agents/coder.md`): точечная правка кода по комментарию — сначала падающий тест (TDD), при смене API contract-first (`contract/main.tsp` + `mise run generate`), обязателен зелёный `mise run check`, `.github/workflows/hexlet-check.yml` не трогать | как `opencode.yml` (включая `issues: write` и `actions: read`), шаг агента получает `GH_TOKEN` | расходуется (общий счёт с `/opencode`, `/oc`) |

- **Общая блокировка правок:** `opencode-fix.yml` использует группу `concurrency` `opencode-<номер>` — ту же, что `opencode.yml` (`cancel-in-progress: false`): `/oc` и `/fix` одного issue/PR не работают параллельно на одной ветке, прогоны ждут очереди. `opencode-explain.yml` читает, не пишет, поэтому стоит в собственной группе `opencode-explain-<номер>` и не ждёт очереди на правку.
- **Общий бюджет PR:** шаг `budget` обоих пишущих воркфлоу считает сумму `run_attempt` по истории прогонов `opencode.yml` (префикс `display_title` `opencode #<N> `) и `opencode-fix.yml` (префикс `opencode-fix #<N> `); чтение истории fail-closed — при сбое API или `jq` шаг `budget` падает и модель не вызывается (исход `budget_outcome` даёт в `report` причину `infra`) — чередование `/oc` и `/fix` не обходит `MAX_PR_RUNS=3`. У `opencode-fix.yml` та же джоба `report` без модели с причинами `limit_exhausted` / `infra` / `timeout` / `agent_failed`.
- **Происхождение ветки PR до авторизации OpenCode:** оба пишущих воркфлоу проверяют `head.repo.full_name` PR в шаге `budget` до `Sign in to OpenCode` (чужой fork → `failure_reason=fork_pr`, отчёт `report` не публикуется), `opencode-explain.yml` — в отдельном шаге `Check PR origin (before OpenCode auth)` перед `checkout` и авторизацией; политика одинакова для обоих каналов комментариев (`issue_comment` и `pull_request_review_comment`).
- **Ограничения:** `timeout-minutes: 15` у `opencode-explain.yml`; у `opencode-fix.yml` — `40` у джобы и `35` у шага с моделью, как в `opencode.yml`. Остановка: **Cancel workflow** у текущего прогона, **Disable workflow** у будущих.

### Автотриаж обращений (`opencode-triage.yml`)

- **Событие:** `issues` с `types: [opened]` — разбираются только что созданные issue. Событие не содержит команды, поэтому инструкция разбора задана в `prompt` воркфлоу.
- **Назначение:** первичный разбор входящего обращения по правилам скилла `triage`: агент читает `AGENTS.md`, `GLOSSARY.md`, `docs/agents/triage-labels.md`, `docs/agents/issue-tracker.md` и `.agents/skills/triage/SKILL.md`, сверяет обращение с текущим кодом (`README.md`, `contract/main.tsp`, `lib/`, `frontend/src/`), задаёт уточняющие вопросы и выставляет метку `needs-info` или `needs-triage`. Код не меняется, PR не открывается — следующие шаги (`to-spec`, `to-tickets`) запускает человек командой `/oc`.
- **Фильтры в `if`:** обращения ботов игнорируются; принимаются только доверенные авторы (`OWNER`, `MEMBER`, `COLLABORATOR`); тикеты, подготовленные скиллами, пропускаются по меткам `ready-for-agent`, `ready-for-human`, `wontfix` — mapping меток зафиксирован в [docs/agents/triage-labels.md](docs/agents/triage-labels.md).
- **Модель:** `opencode/deepseek-v4.1-flash` — та же, что у интерактивного агента.
- **Авторизация:** тот же OIDC-обмен, что в `opencode.yml` (шаг `Sign in to OpenCode`, единственный секрет — `OPENCODE_CLIENT_ID`), статического ключа модели в файле нет; `actions/checkout` выполнен с `persist-credentials: false`.
- **Права задания:** `contents: read`, `id-token: write` (OIDC-токен), `issues: write` (правки меток триажа через `gh`), `pull-requests: read`; шаг с агентом получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
- **Ограничения:** `timeout-minutes: 15` у задания; `concurrency` — по одному прогону на номер issue (`cancel-in-progress: false`). Остановка: **Cancel workflow** у текущего прогона, **Disable workflow** у будущих.
- **Результаты:** комментарий-разбор от имени приложения OpenCode и метка триажа в issue; логи прогонов — во вкладке **Actions** репозитория.

### Независимое авторевью (`opencode-review.yml`)

- **Событие:** `pull_request` с `types: [opened, synchronize, reopened, ready_for_review]` — ревьюется каждый PR и каждое обновление ветки. Используется обычный `pull_request` (не `pull_request_target`): код и воркфлоу берутся из своего репозитория, чужие fork не запускаются и не получают ключ модели.
- **Отдельно от реализации:** ревьюер не продолжает сессию `implement-spec`, не правит код и не меняет PR — только замечания комментарием. Решение о мерже остаётся за человеком; комментарий авторевью сам ничего не исправляет и не запускает.
- **Реализация:** обычный **OpenCode CLI** (`opencode run --model opencode/deepseek-v4.1-flash --agent review`), обработчик `opencode github run` не используется — на PR от приложения OpenCode он может получить `permission: none`. Текст ревью публикует отдельный шаг командой `gh pr comment` с шапкой «Независимое авторевью (head SHA …, прогон Actions …)»; отчёты лежат в `/tmp/pr-review/`, в рабочее дерево не пишутся.
- **Кто ревьюется:** ветки только своего репозитория; release-PR от release-please (`release-please--…`) пропускаются; допускаются доверенные авторы (`OWNER`, `MEMBER`, `COLLABORATOR`) **и** PR, созданные приложением OpenCode (`opencode-agent[bot]`) — фильтр по типу `Bot` отключил бы авторевью PR от `implement-spec`.
- **Критерии:** воркфлоу явно передаёт агенту содержимое [REVIEW.md](REVIEW.md) (запрет пересечений броней и атомарность под `Mutex`, временные правила, контрактная цепочка `contract/main.tsp` → `mise run generate`, коды `201`/`409`/`422`, тесты основного/негативного/соседнего сценариев, заполненность шаблона PR). Агент читает связанные issue, спецификацию и согласование по ссылкам из описания PR (`gh issue view`), учитывает уже разобранные замечания; недоступные ссылки или выход за согласованный объём отмечаются как пробел.
- **Права задания:** `contents: read`, `issues: read`, `actions: read`, `checks: read`, `statuses: read`, `pull-requests: write` (комментарий), `id-token: write` (OIDC-обмен в OpenCode Console, как в `opencode.yml`).
- **Ограничения:** `timeout-minutes: 15`; `concurrency` — `opencode-review-<номер PR>` с `cancel-in-progress: true` (новый push отменяет устаревшее ревью).
- **Настройки агента:** `.opencode/agents/review.md` запрещает `edit` и все shell-команды, кроме read-only (`git diff/log/show/status`, `mise run check*/test*`, `gh issue view`, `gh pr view/checks/diff`); агент не может изменить PR — публикация остаётся шагом воркфлоу.

### Браузерная проверка PR (`check.yml`, джоба `browser-verify`)

- **Только `pull_request`**, без секрета модели: `mise run install` + `build` + `PLAYWRIGHT_TRACE=on mise run test:e2e` (trace и скриншоты включаются явной переменной — по умолчанию у успешного прогона записей нет).
- Checkout на **точный `github.event.pull_request.head.sha`** (обычный checkout PR берёт временный merge-коммит) с проверкой `git rev-parse HEAD` против этого SHA.
- Артефакт `actions/upload-artifact@v4` под именем `browser-verify-<head SHA>` (retention 14 дней, выгружается при любом исходе): `e2e/test-results/` с `trace.zip`, логом прогона и `verification-summary.md` (PR, ожидаемый и фактический SHA, статус, список артефактов) и HTML-отчёт `e2e/playwright-report/`.
- Человек перед мержем сверяет SHA артефакта с текущим head PR: после нового push артефакт старой версии остаётся свидетельством прежней версии, проверку повторяют. Авторевью, идущее параллельно с CI, может ещё не видеть артефакт.

### Регулярный аудит по расписанию (`opencode-audit.yml`)

- **События в одном файле:** `schedule` с cron `17 6 * * *` и `timezone: Europe/Moscow` (один запуск в сутки — в 06:17 по Москве; рядом с `cron` указан часовой пояс, потому что по умолчанию Actions считает время в UTC) и `workflow_dispatch` с выбором режима `mode: live` (реальный Lighthouse по `APP_URL`) / `mode: training` (учебный отчёт с подготовленной находкой) / `mode: unavailable` (имитация недоступного стенда: `summary.json` с `data_available: false`, `status: unavailable`, `http_code: 503` собирается **без обращения к `APP_URL`** — безопасная проверка сценария `no_data` без риска для живого стенда). Файл лежит в основной ветке, расписание включено; GitHub может задержать или пропустить ночной запуск, поэтому для сдачи достаточно успешного ручного прогона **Run workflow** из основной ветки.
- **Данные:** адрес стенда берётся из переменной репозитория `APP_URL` (`https://hexlet-ai-386.6411130.xyz`), секрета он не требует. Шаг `Collect audit report` сначала проверяет доступность (`curl -o /dev/null -w '%{http_code}'`), затем снимает Lighthouse (`npx --yes lighthouse "$APP_URL" --only-categories=performance,accessibility,best-practices,seo`, JSON + HTML) и через `node` формирует компактную сводку `.audit-reports/summary.json`: `url`, `run_url`, `mode`, `data_available`, `scores` четырёх категорий в процентах и `findings` — до 5 аудитов с `score < 0.9`, отсортированных по значимости. Модель в этом шаге не участвует.
- **Три разных исхода, которые агент не путает:** `data_available: false` (стенд недоступен / данных нет — **отдельная** отметка, она НЕ подтверждает, что прошлые дефекты исправлены), `findings` непустой (создаётся один issue по главной находке) и чистый результат при `data_available: true` (issue не создаётся). Сбой самого Lighthouse тоже фиксируется отдельно (`status: lighthouse_error`, прогон красный).
- **Внешние данные для регулярного анализа (`GET /api/metrics`, коллектор ошибок, Search Console — «Что дальше» п. 3):** между `Collect audit report` и `Classify audit findings` шаг `Collect external signals` (`script/collect_external_signals.rb` + `lib/external_signals.rb`, только stdlib — `bundle install` не нужен) пишет `.audit-reports/external-signals.json` с тремя источниками: **метрики приложения** `GET $APP_URL/api/metrics` (`requests_total`, `status_2xx/4xx/5xx`, `bookings_created`, `bookings_conflicts`, `validation_errors`, `uptime_seconds`, `meeting_types_count`, `upcoming_bookings_count` — маршрут добавлен в контракт `contract/main.tsp`, опрос самого эндпоинта счётчики не изменяет); **коллектор ошибок** — переменная репозитория `ERROR_COLLECTOR_URL` и опциональный секрет `ERROR_COLLECTOR_TOKEN` (отправляется как `Authorization: Bearer …`), формат ответа `{"unresolved_count": N, "top_error": "…"}` или массив нерешённых событий; **Search Console** — `SEARCH_CONSOLE_URL` и опциональный секрет `SEARCH_CONSOLE_TOKEN`, формат `{"indexing_errors": N, "affected_urls": [...]}`. Переменные и секреты задаются в Settings → Secrets and variables → Actions; незаполненные источники просто помечаются `not_configured`. Превышение порогов даёт находки с фиксированными id: `metrics-5xx-errors` (`status_5xx > 0`), `metrics-high-conflict-rate` (`bookings_conflicts >= 5` и больше, чем `bookings_created`), `error-collector-unresolved`, `search-console-indexing`. Отказ или недоступность источника **не роняют прогон** (стенд может стоять на старой версии без `/api/metrics`): статус фиксируется как `unavailable` с `reason`.
- **Детерминированная классификация до агента (`lib/audit_classifier.rb` + `script/classify_audit.rb`, только stdlib `json` — запускается системным ruby раннера):** шаг `Classify audit findings` выгружает `.audit-reports/issues.json` (`gh issue list --state all --limit 100 --json number,title,state,url,closedAt,body`) и `.audit-reports/merged-prs.json` (`gh pr list --state merged --limit 100 --json number,title,url,mergedAt,body,closingIssuesReferences`) и пишет `.audit-reports/classification.json` — одно из пяти состояний с готовым `action`: `no_data` → `report_no_data` (в `unverified_open_issues` — **все открытые задачи аудита**: отсутствие данных НЕ подтверждает, что эти дефекты исправлены), `clean` → `none`, `existing_open` → `skip_duplicate`, `regression` → `create_regression_issue`, `new_finding` → `create_issue`. Логика чистая (вход — распарсенные JSON выгрузок) и покрыта `test/audit_classifier_test.rb` всеми пятью состояниями. Четвёртый необязательный аргумент скрипта — `.audit-reports/external-signals.json`: внешние находки объединяются с lighthouse-находками (те же маркеры `[audit:<id>]`, приоритет у основной сводки, дедупликация по `id`), в результат добавляется блок `external_sources` со статусами трёх источников (`available` / `not_configured` / `unavailable`) — агент обязан отразить их все в `.audit-reports/agent-output.md`. Вызов без четвёртого аргумента совместим со старым поведением.
- **Регрессия ≠ дубликат ≠ новая находка:** при `state: regression` открытого issue по `[audit:<id>]` нет, но есть закрытый — классификатор берёт самый свежий закрытый issue (по `closedAt`/`number`) и самый свежий смерженный PR, ссылающийся на него (`#<number>` в заголовке/теле или `closingIssuesReferences`); агент обязан создать задачу с заголовком `Аудит (<id>) [регрессия]: …` и ссылками на `previous_issue` и `fixing_pr` (если PR не найден — issue закрывали без PR, это отмечается). При `no_data` (в том числе учебный `mode: unavailable`) агент перечисляет `unverified_open_issues` и явно пишет, что отсутствие данных не подтверждает исправление.
- **Дедупликация:** стабильный ключ находки — Lighthouse audit `id` (`[audit:meta-description]` в заголовке/теле issue). Открытый issue по тому же `id` — `existing_open`: дубликат и повторный комментарий не создаются. Решение о реализации находки принимает человек (далее — спецификация и тикеты).
- **Права и ограничения:** `permissions` — `contents: read`, `id-token: write` (OIDC-обмен на временный `OPENCODE_API_KEY`), `issues: write` (создание issue), `pull-requests: read` (список смерженных PR для классификации регрессий); `contents: write` и `pull-requests: write` не выданы, агент код не меняет и PR не открывает. Агент получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}` и `use_github_token: true`; единственный секрет — `OPENCODE_CLIENT_ID`. `timeout-minutes: 15`, `concurrency` — `group: opencode-audit`, `cancel-in-progress: false` (не более одного аудита, ожидание очереди).
- **Хранение результатов:** отчёты пишутся в `.audit-reports/` — каталог добавлен в `.gitignore`, поэтому сводки и вывод агента не попадают в коммиты (переменная `APP_URL` и `external_directory: deny` в `opencode.json` позволяют агенту читать файлы внутри репозитория). Тот же каталог выгружается артефактом `audit-report-<run id>` (`include-hidden-files: true`, `if-no-files-found: error`, retention 14 дней), а вывод агента дублируется в **Job Summary** прогона — одной ссылки на временный артефакт недостаточно.
- **Где смотреть и фактические результаты ручных запусков из `master`:**
  - 1-й запуск (`mode: live`, `APP_URL=https://hexlet-ai-386.6411130.xyz`): [прогон 46436694430](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46436694430) (`success`) — Lighthouse нашёл реальное нарушение контраста кнопки «Записаться →» (`color-contrast`, 3.55:1 при норме 4.5:1), агент автоматически создал [issue #9](https://github.com/azeos1101/ai-for-developers-project-387/issues/9) с маркером `Audit key: [audit:color-contrast]`.
  - 2-й запуск с теми же данными (после добавления `include-hidden-files: true`): [прогон 46437740247](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46437740247) (`success`) — сохранён полный артефакт `audit-report-46437740247` (`lighthouse.report.html`, `lighthouse.report.json`, `summary.json`, `agent-output.md`) и **Job Summary**; агент нашёл открытый `#9` по `[audit:color-contrast]` и **не создал дубликат и повторный комментарий**.
  - Все запуски: [Actions → `opencode-audit`](https://github.com/azeos1101/ai-for-developers-project-387/actions?query=workflow%3Aopencode-audit); задачи аудита: [Issues](https://github.com/azeos1101/ai-for-developers-project-387/issues?q=is%3Aissue+%22Audit+key%22).

### Кастомные агенты (`.opencode/agents/`)

Воркфлоу агентной разработки вызывают отдельных кастомных агентов с разными правами — это отделяет чтение и ревью от правки кода. Настройки задаются в frontmatter `.opencode/agents/<имя>.md`: ключ `permission:` (map с `edit`, `write`, `bash`; для `bash` срабатывает last-match-wins — последнее совпадение выигрывает), `mode: all` означает, что агент может быть основным вызванным (`--agent`, параметр `agent:` шага). Права агентов и их привязка к воркфлоу проверяет `test/agents_config_test.rb`.

| Агент | Роль | Права | Привязка к воркфлоу |
|---|---|---|---|
| [`reader`](.opencode/agents/reader.md) | read-only чтение, исследование и объяснения: код, архитектура, контракт `contract/main.tsp`, ADR, diff и issues; текст PR/issues трактует как недоверенные данные | `mode: all`; `edit` и `write` — `deny`; `bash`: `"*": deny`, разрешены только read-only `git status/diff/log/show*`, `gh issue view/list*`, `gh pr view/list/diff/checks*` | `opencode-explain.yml` (`/explain`) — шаг `Run OpenCode` с `agent: reader` |
| [`review`](.opencode/agents/review.md) | независимое ревью текущего diff: замечания текстом, код и PR не меняет | `mode: all`; `edit` и `write` — `deny`; `bash`: `"*": deny`, разрешены только read-only git/gh и `mise run check*/test*` | `opencode-review.yml` — `opencode run --agent review`, публикация отдельным шагом |
| [`coder`](.opencode/agents/coder.md) | внесение и проверка правок кода: сначала падающий тест (TDD), при смене API contract-first, завершение только зелёным `mise run check` | `mode: all`; `edit` и `write` — `allow`; `bash`: `"*": allow` с явными `deny` на `git push --force*`, `git push -f*`, `git reset --hard*`, `git clean -fd*`, `gh pr merge*`, `gh repo delete*` | `opencode-fix.yml` (`/fix`) — шаг `Run OpenCode` с `agent: coder` |
| [`advisor`](.opencode/agents/advisor.md) | совет сильной модели при тупике (одна и та же ошибка проверки дважды) или по архитектурному вопросу | `mode: subagent`; правка файлов запрещена, из shell только `git diff *` и `git log *` | вызывается агентом реализации по правилам `AGENTS.md`, не воркфлоу |

### Проектные скиллы (`.agents/skills/`, `.claude/skills/`) — «Что дальше» п. 5

Повторяющиеся сценарии работы репозитория вынесены в три проектных скилла: исходник — `.agents/skills/<имя>/SKILL.md`, а `.claude/skills/<имя>` — относительный симлинк `../../.agents/skills/<имя>` (единый исходник для OpenCode и Claude Code). **Model-invoked** скиллы агент подхватывает сам по `description`; **user-invoked** (`disable-model-invocation: true`) вызывает только человек по имени — так он не тратит постоянный контекст. Структуру, frontmatter, режимы вызова и симлинки проверяет `test/project_skills_test.rb`.

| Скилл | Режим вызова | Содержание и переиспользование |
|---|---|---|
| `contract-change` | model-invoked | contract-first чеклист любой правки API: `contract/main.tsp` → `mise run generate` (без ручных правок `openapi/`, `frontend/src/sdk/`, `generated/ruby-sinatra/`) → `lib/app.rb` + use-case/store по TDD (rack-test + `Committee`) → UI на сгенерированном SDK + Playwright e2e → зелёный `mise run check` |
| `pr-review-cycle` | user-invoked (`disable-model-invocation: true`) | цикл доведения PR: шаблон `.github/pull_request_template.md`, критерии `REVIEW.md`, разбор комментария `opencode-review` и правки через `/fix`, общий бюджет `MAX_PR_RUNS=3` для `/oc` и `/fix`, артефакт `browser-verify-<head SHA>` на финальном head, регресс-защита (правило в `REVIEW.md` + тест), решение о мерже — за человеком |
| `audit-triage` | model-invoked | разбор прогона регулярного аудита: пять состояний `lib/audit_classifier.rb` (`no_data` / `clean` / `existing_open` / `regression` / `new_finding`), маркер `Audit key: [audit:<id>]`, обязательные `previous_issue` + `fixing_pr` при регрессии, `unverified_open_issues` при `no_data` и обязательный блок статусов `app_metrics` / `error_collector` / `search_console` в `.audit-reports/agent-output.md`; **переиспользуется воркфлоу**: `prompt` шага `Run OpenCode Audit` в `opencode-audit.yml` явно ссылается на `.agents/skills/audit-triage/SKILL.md`, оставаясь самодостаточным |

**Итог раздела «Что дальше» (`docs/assignment.md`) — все 5 пунктов выполнены:**

1. **Регрессия ≠ отсутствие данных ✅** — `lib/audit_classifier.rb` с пятью состояниями и шагами `Classify audit findings` / `Collect external signals` в `opencode-audit.yml` (подробнее — выше в разделе «Регулярный аудит»).
2. **Воркфлоу разделены по сценариям, у каждого своя команда `mentions` ✅** — `/explain` (`opencode-explain.yml`), `/fix` (`opencode-fix.yml`) рядом с общей `/oc` (`opencode.yml`), отдельно автотриаж (`opencode-triage.yml`) и авторевью (`opencode-review.yml`).
3. **Внешние данные для регулярного анализа ✅** — `GET /api/metrics`, коллектор ошибок и Search Console собирает шаг `Collect external signals` (`script/collect_external_signals.rb` + `lib/external_signals.rb`), находки объединяются с классификацией по `[audit:<id>]`.
4. **Кастомные агенты с разными правами ✅** — `reader`/`review` только читают, `coder` правит с запретом разрушительных команд, `advisor` — субагент-советник (см. «Кастомные агенты» выше, проверяет `test/agents_config_test.rb`).
5. **Скиллы вынесены и переиспользуются ✅** — три проектных скилла выше: `contract-change` и `audit-triage` ловятся агентом автоматически, `pr-review-cycle` задаёт командный цикл PR, `audit-triage` подключён к `opencode-audit.yml`.

### Выводы и самооценка работы с GitHub-агентом

- **Узким местом в CI чаще оказывается окружение, а не модель.** Первые два запуска `implement-spec` упёрлись в таймаут не из-за `deepseek-v4.1-flash`, а из-за запуска `rackup` через обёртку `mise run run` в `e2e/playwright.config.ts`: после завершения тестов осиротевшая Puma держала открытым stdout-пайп, и каждая команда вида `playwright test | tail` висела 10 минут. Замена на `exec bundle exec rackup` сократила весь цикл реализации трёх тикетов (`#4–#6`) до ~9 минут.
- **Права и детали GitHub Actions нужно проверять на реальных прогонах, а не только по YAML.** На практике пришлось уточнить четыре конкретные настройки:
  - передавать `-R "$GITHUB_REPOSITORY"` в `gh` для шагов без `checkout` (`budget`, `report`);
  - выдать джобе `report` право `pull-requests: write` (одного `issues: write` недостаточно для комментария `limit_exhausted` в PR);
  - считать бюджет PR по полю `display_title` (а не `name`) в Actions API и пропускать `report` при `skipped`-прогонах, чтобы отфильтрованные ответы бота не тратили лимит;
  - включить `include-hidden-files: true` и `if-no-files-found: error` у `actions/upload-artifact@v4`, иначе скрытый каталог `.audit-reports/` тихо не загружался в артефакт.
- **Независимое авторевью действительно находит дефекты, а не повторяет линтер.** Вынос ревью в отдельный запуск CLI с критериями из [REVIEW.md](REVIEW.md) сразу поймал реальную проблему: HTML-атрибут `maxLength` на полях темы и заметки молча обрезал вставленный текст и делал клиентскую валидацию недостижимой, а в соседнем сценарии на экране успеха не проверялось отсутствие блоков. Правки внесли через построчный (`pull_request_review_comment`) и общий (`issue_comment`) комментарии в PR #8, а проблему с `maxLength` закрепили регрессионным e2e-тестом и новым §7 в `REVIEW.md`.
- **Границы ответственности и дедупликация обязательны.** Явный лимит `MAX_PR_RUNS=3` до вызова модели остановил 4-й учебный запрос ([46427621693](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46427621693)) без траты токенов, а стабильный ключ `[audit:<id>]` в регулярном аудите не дал повторному прогону расплодить дубликаты `#9`. Решения о согласовании плана, разборе замечаний и мерже удобно и предсказуемо остались за человеком.

---

<details>
<summary>Автоматические тесты Хекслета</summary>

Тесты запускаются на каждый коммит. За запуск отвечает файл `.github/workflows/hexlet-check.yml` — не удаляйте и не переименовывайте ни его, ни репозиторий.

</details>

## О Хекслете

[Хекслет](https://ru.hexlet.io/) — школа программирования: авторские программы обучения с практикой, поддержкой наставников и реальными проектами, которые остаются в резюме. Этот репозиторий — один из таких проектов.
