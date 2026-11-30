# План проекта «Календарь звонков (продолжение)»

Начало работ: **2026-11-29**. Задание целиком — [assignment.md](assignment.md); шаги ниже — по его разделу «Шаги проекта» (шаги 1–5) и приёмке из раздела «Проверка проекта».

Это продолжение 1-го проекта «Календарь звонков»: база — репозиторий <https://github.com/azeos1101/ai-for-developers-project-386>, релиз [`v1.0.0`](https://github.com/azeos1101/ai-for-developers-project-386/releases/tag/v1.0.0), рабочий стенд <https://hexlet-ai-386.6411130.xyz>. Новый репозиторий — `azeos1101/ai-for-developers-project-387`, в нём свой трекер GitHub Issues.

Роли моделей: реализацию и скиллы Покока ведёт локальный агент **Qwen3.8-Flash-Next IQ3_S (High)** через OpenCode (Strata), оркестрацию и ревью диффа — оркестратор, финальную приёмку этапа — человек. Готово = `mise run check` зелёный + ревью + проверка человеком. Один тикет = одна новая сессия.

## Итоги 1-го проекта (перенесены как база)

| Результат | Ссылка |
|---|---|
| Приложение и релиз `v1.0.0` | <https://github.com/azeos1101/ai-for-developers-project-386/releases/tag/v1.0.0> |
| Карта решений (17 вопросов) | [#1](https://github.com/azeos1101/ai-for-developers-project-386/issues/1) |
| Спецификация бронирования | [#19](https://github.com/azeos1101/ai-for-developers-project-386/issues/19) |
| Вертикальные тикеты реализации | #20–#32: <https://github.com/azeos1101/ai-for-developers-project-386/issues/20>…<https://github.com/azeos1101/ai-for-developers-project-386/issues/32> |
| Docker и деплой | [#33](https://github.com/azeos1101/ai-for-developers-project-386/issues/33) |
| Рабочий стенд (VPS + Caddy, демо-данные) | <https://hexlet-ai-386.6411130.xyz> |

В базе: Sinatra + React/Vite, контракт `contract/main.tsp` → `openapi/` + SDK + `generated/ruby-sinatra/`, `mise run check` (линт, rack-тесты, Playwright e2e, `generate:check`), `Dockerfile` со стартом по `PORT`, `deploy/` под VPS, CI `check.yml`, release-please, `AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, скиллы Покока в `.agents/skills/` и настройки в `docs/agents/`.

## Доработка для шагов 3–5 (выбрана)

**«Тема и заметка к звонку»**: гость при записи может указать тему звонка и заметку, владелец видит их в списке предстоящих встреч. Issue с потребностью формулируется словами пользователя («хочу видеть тему разговора рядом с записью»), без готового технического решения.

Сценарии для спецификации (по шагу 3):
- **основной** — бронь создаётся с темой/заметкой, они возвращаются в API и видны владельцу;
- **негативный** — пересечение времени по-прежнему даёт 409, валидация полей — 422;
- **соседний** — обычная бронь без темы/заметки работает как раньше.

Если меняется API — правка `contract/main.tsp`, `mise run generate`, коммит сгенерированного (правила `AGENTS.md` сохраняются).

## Состояние

**2026-11-29: шаг 1 ✅:**
- код `v1.0.0` из `ai-for-developers-project-386` перенесён в `387`, `.github/workflows/hexlet-check.yml` не тронут;
- `docs/assignment.md` пересобран из HTML-страниц 2-го проекта, `docs/plan.md` обновлён под шаги 1–5;
- трекер в `docs/agents/issue-tracker.md` и `AGENTS.md` переведён на `azeos1101/ai-for-developers-project-387`, ссылки на карту `#1` и спецификацию `#19` 1-го проекта сохранены;
- `README.md`: заголовок, бейдж и `git clone` на `387`, рабочая ссылка стенда (`https://hexlet-ai-386.6411130.xyz`) и команды запуска сохранены, добавлены ссылки на `v1.0.0`, `#19`, `GLOSSARY.md`, `docs/adr/`;
- triage-метки (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`) созданы в GitHub.

**2026-11-30: шаг 2 ✅ (подтверждено прогонами в GitHub Actions):**
- GitHub App `opencode-agent` установлен на 387; авторизация — обмен OIDC-токена Actions на временный `OPENCODE_API_KEY` в OpenCode Console (`https://opencode.ai/console/auth/oauth/token`), единственный секрет — `OPENCODE_CLIENT_ID`, статического ключа модели в репозитории и Secrets нет;
- **модель раннера выбрана: `opencode/deepseek-v4.1-flash`** (Strata локальная, из GitHub Actions недоступна); `mentions` заданы явно: `/opencode,/oc`; включено «Allow GitHub Actions to create and approve pull requests» (понадобится release-please на шаге 4);
- создан `.github/workflows/opencode.yml`: события `issue_comment` / `pull_request_review_comment` (`types: [created]`), фильтры (не бот, доверенный автор `OWNER/MEMBER/COLLABORATOR`, для review-comment — только PR из своего репозитория, наличие команды в тексте), `timeout-minutes: 20`, `concurrency` по номеру issue/PR, права `contents: read` / `id-token: write` / `issues: write` / `pull-requests: read`, checkout с `fetch-depth: 1` и `persist-credentials: false`, шаг `GH_TOKEN`;
- `opencode.json`: добавлен `"permission": { "external_directory": "deny" }` (иначе на раннере зависает на запросе доступа вне репозитория), убран блок `agents.plan` с моделью `kimi-code-plan-global/k3.1-pro` — она недоступна на раннере; та же строка `model:` убрана из `.opencode/agents/review.md` и `advisor.md`, субагенты наследуют активную модель;
- `README.md`: добавлен раздел «Автоматизация разработки (GitHub Actions)» с описанием всех воркфлоу, модели, авторизации, `mentions` и места просмотра прогонов;
- **демо шага 2 подтверждено:** воркфлоу замержен в основную ветку; в issue [#1](https://github.com/azeos1101/ai-for-developers-project-387/issues/1) пришёл ответ `opencode-agent` на команду (прогон [46290655709](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290655709) — `success`, 29 с, корректный разбор `docs/agents/`, `.agents/skills/` и `AGENTS.md`); антицикл ботов подтверждён: прогон [46290699116](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46290699116) на собственный комментарий `opencode-agent` получил статус `skipped`.

**2026-11-30: шаг 3 ✅ (спека и тикеты опубликованы, согласование получено):**
- создан `.github/workflows/opencode-triage.yml`: событие `issues` с `types: [opened]`, инструкция разбора в `prompt` (скилл `triage`: чтение `AGENTS.md`/`GLOSSARY.md`/`docs/agents/`, сверка с кодом, вопросы по трём сценариям, валидации, контракту и UI, метка `needs-info`/`needs-triage` через `gh`, код не менять, PR не открывать);
- фильтры: не бот, доверенный автор `OWNER/MEMBER/COLLABORATOR`, пропуск подготовленных тикетов по меткам `ready-for-agent` / `ready-for-human` / `wontfix`; `timeout-minutes: 15`, `concurrency` по номеру issue, права `contents: read` / `id-token: write` / `issues: write` / `pull-requests: read`, OIDC-шаг и `GH_TOKEN` как в `opencode.yml`;
- `README.md` дополнен строкой в таблице воркфлоу и подразделом «Автотриаж обращений (`opencode-triage.yml`)»;
- **автотриаж проверен на живом обращении:** issue [#2](https://github.com/azeos1101/ai-for-developers-project-387/issues/2) «тема разговора и заметка гостя», прогон автотриажа [46313008263](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46313008263) — `success` (комментарий-разбор и уточняющие вопросы в issue);
- человек ответил на вопросы в #2; `to-spec`/`to-tickets` опубликовали **спецификацию [#3](https://github.com/azeos1101/ai-for-developers-project-387/issues/3)** (основной, негативный `422`/`409`, соседний сценарии, контрактная цепочка TypeSpec, границы тестирования) и **тикеты [#4–#6](https://github.com/azeos1101/ai-for-developers-project-387/issues/4)** с зависимостями (#4 → #5, #6) — прогон [46313368880](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46313368880) — `success`; тикеты помечены `ready-for-agent`, автотриаж их пропускает;
- **согласование человеком получено** комментарием в [#2](https://github.com/azeos1101/ai-for-developers-project-387/issues/2) — сценарии, контракт и границы подтверждены, PR ещё не открывался.

**2026-11-30: шаг 4 ✅ (цикл issue → PR → ревью → правки → мерж пройден с агентом):**
- инфраструктура (`REVIEW.md`, `.github/pull_request_template.md`, `opencode-review.yml`, бюджет `MAX_PR_RUNS=3` в `opencode.yml` с джобой `report`, джоба `browser-verify` в `check.yml`) замержена коммитом `df9a661`, затем `74e86c3` (правка `-R` в `gh` и таймаута) и `601f901` (`pull-requests: write` джобе `report`);
- `implement-spec` по спецификации [#3](https://github.com/azeos1101/ai-for-developers-project-387/issues/3) собрал **PR #8** «тема и заметка к звонку» с ветки `opencode/issue2-20261130083229`: тикеты закрыты коммитами `07653bd` (#4, контракт + API), `cfeaa65`/`d08c3bb`/`6f4413e`/`aacae61` (#5, экраны подтверждения/успеха и ошибки лимитов), `732f93b` (#6, карточка предстоящих событий);
- **авторевью работало на каждый push** PR: комментарий `opencode-agent` сверял diff с `REVIEW.md`, спецификацией и тикетами; замечание про скрытую обрезку `maxLength` разобрано и превращено в регресс-защиту — правка `REVIEW.md` + e2e-тест в `aacae61`;
- **браузерная проверка head SHA подтверждена:** артефакт `browser-verify-aacae61e0f74973f6f11c83a50956baf69e290fb` (trace, скриншоты, `verification-summary.md`) сверен с head PR — [прогон 46409442407](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46409442407);
- **исчерпание бюджета показано без нового вызова модели:** после третьего обращения к `/oc` в PR шаги с моделью пропущены, джоба `report` опубликовала отчёт «нужен человек» с причиной `limit_exhausted` — [прогон 46427621693](https://github.com/azeos1101/ai-for-developers-project-387/actions/runs/46427621693);
- **мерж-решение принял человек:** PR #8 слит в `master` коммитом [`f0a0ef2`](https://github.com/azeos1101/ai-for-developers-project-387/commit/f0a0ef2) (merge-commit от `opencode-agent`), issues [#2–#6](https://github.com/azeos1101/ai-for-developers-project-387/issues/2) закрыты;
- **release-please собрал release-PR:** PR #7 обновлён до `chore(master): release 1.1.0` (`feat` + `fix` по Conventional Commits) — включённое «Allow GitHub Actions to create and approve pull requests» сработало.

**2026-11-30: шаг 5 🟡 (воркфлоу аудита подготовлен локально):**
- создан `.github/workflows/opencode-audit.yml`: в одном файле `schedule` (`cron: 17 6 * * *`, `timezone: Europe/Moscow`, ровно один запуск в сутки) и `workflow_dispatch` с выбором `mode: live` / `mode: training`; `concurrency` — `group: opencode-audit`, `cancel-in-progress: false`; `timeout-minutes: 15`;
- права строго под фактические операции: `contents: read`, `id-token: write` (OIDC-обмен), `issues: write` (создание issue) — **без** `contents: write` и без `pull-requests: write`: агент код не меняет, PR не открывает; шаг агента получает `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}` и `use_github_token: true`, единственный секрет — `OPENCODE_CLIENT_ID`;
- шаг `Collect audit report` (без модели): проверка доступности `APP_URL` через `curl`, затем Lighthouse (`--only-categories=performance,accessibility,best-practices,seo`, JSON + HTML) и компактная сводка `.audit-reports/summary.json` через `node` — `url`, `run_url`, `mode`, `data_available`, `scores` категорий и до 5 `findings` с `score < 0.9` (ключ — audit `id`). Три исхода разделены: `unavailable` (`data_available: false`, отсутствие данных **не** значит «дефект исправлен»), непустой `findings` и чистый результат; сбой Lighthouse — отдельно (`lighthouse_error`, прогон красный);
- `mode: training` готовит явно помеченный учебный отчёт с подготовленной находкой `[Учебный аудит]` (`meta-description`) — демонстрация создания issue, когда реальных проблем нет;
- `prompt` агента: чтение `.audit-reports/summary.json`, `AGENTS.md` и `docs/agents/issue-tracker.md`, обзор `gh issue list --state all --limit 100 --json number,title,state,labels,body`, дедупликация по открытому issue с тем же `[audit:<id>]` (нет дубликата и повторного комментария), один `gh issue create` по главной находке с `Audit key: [audit:<id>]`, `APP_URL`, ссылкой на прогон, метриками, предлагаемым действием и пометкой, что решение принимает человек; повторное появление после закрытого issue связывается ссылкой; итог — в `.audit-reports/agent-output.md`;
- вывод агента публикуется в **Job Summary** (`Publish step summary`, `if: always()`), каталог `.audit-reports/` выгружается артефактом `audit-report-<run id>` (retention 14 дней) и добавлен в `.gitignore` — отчёты не попадают в коммиты и при этом доступны агенту внутри репозитория (`external_directory: deny`);
- `README.md`: строка в таблице воркфлоу и подраздел «Регулярный аудит по расписанию (`opencode-audit.yml`)»;
- **осталось:** два ручных прогона **Run workflow** из основной ветки (`live` и, при необходимости, `training`) — найти отчёт, вывод и созданный issue; повторным прогоном убедиться, что дубликатов нет; добавить в README ссылки на прогоны и личные выводы о работе GitHub-агента.

## План по шагам

### Шаг 1. Описание проекта и перенос в новый репозиторий
Критерии приёмки: приложение и настройки воркфлоу Покока перенесены; адрес трекера обновлён, ссылки на исходные решения сохранены; автопроверка зелёная; в README работающий адрес приложения либо воспроизводимые команды запуска.

### Шаг 2. Установка и настройка агента в GitHub
Сторона GitHub, локально готовится `.github/workflows/opencode.yml` и описание:
- GitHub App OpenCode + ключ провайдера в Secrets (`model`, `mentions` по умолчанию `/opencode` `/oc`);
- события `issue_comment` и `pull_request_review_comment` с `types: [created]`, фильтр доверенного автора, игнор ботов;
- права: `contents: read`, `id-token: write`, `persist-credentials: false`; `issues: write` + `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}` для публикации спецификации и тикетов через `gh`;
- `"external_directory": "deny"` в `opencode.json`; `timeout-minutes`, `concurrency`;
- описание воркфлоу в README; демо: `/oc explain this issue` в issue, ответ и прогон в Actions.

### Шаг 3. Работа с issue и triage
- issue с потребностью «тема и заметка к звонку»; разбор `/oc` по скиллу `triage`;
- `to-spec` → спецификация (три сценария выше), `to-tickets` → небольшой граф тикетов с зависимостями; согласование комментарием в исходном issue;
- воркфлоу автотриажа на `issues` (`prompt`, тайм-аут, доверенные авторы, `concurrency`); тикеты от `to-tickets` отсекаются по меткам из `docs/agents/`.

### Шаг 4. От issue к pull request и ревью
- авторевью на `pull_request` до PR реализации (OpenCode CLI + `gh pr comment`, `actions/checks/statuses: read`, `pull-requests: write`, критерии из `REVIEW.md`, тайм-аут, `concurrency` с отменой);
- шаблон `.github/pull_request_template.md` (проверки / риск / откат), `REVIEW.md` с критериями календаря;
- предел запусков на PR (например, 3) до вызова модели, причина `limit_exhausted` + SHA + ссылка на логи;
- `implement-spec` по согласованной спецификации → PR со связками issue/spec/тикеты/согласование, `Closes #N`;
- правки по общим и построчным комментариям; независимая браузерная проверка head SHA (Playwright trace в артефакте, явный `github.event.pull_request.head.sha`);
- регресс-защита одной найденной проблемы; после мержа — release-PR от release-please (в 387 заранее включить «Allow GitHub Actions to create and approve pull requests»).

### Шаг 5. Регулярные задачи по расписанию
- один воркфлоу: `schedule` (не чаще раза в сутки, `timezone: Europe/Moscow`) + `workflow_dispatch`, `prompt`, тайм-аут, `concurrency`;
- данные: Lighthouse-отчёт по `APP_URL` стенда либо учебный отчёт с подготовленной находкой;
- артефакт с отчётом, вывод агента в issue/комментарии, issue по находке с проверкой дублей; отчёты — не в коммитах;
- ручной запуск **Run workflow** из основной ветки — этого достаточно для сдачи;
- выводы о работе GitHub-агента в README.

### Приёмка
Четыре зоны приёмки (Функциональность / Проверяемость / Настройка агентной разработки / Следы работы в GitHub) — в [assignment.md](assignment.md), раздел «Проверка проекта». Автопроверка Хекслета (`hexlet-check`) проверяет только сборку Docker-образа и ответ главной страницы.

## Принятые решения (действуют из 1-го проекта)

1. Стек не меняется: Ruby + Sinatra, React (JSX) + Vite, SDK через `@hey-api/openapi-ts`, сервер по контракту (`committee`, Schemathesis отдельно).
2. Коммиты: Conventional Commits по-русски; коммит реализации ссылается на тикет **нового** трекера: `feat: тема и заметка к звонку (#N)` — нумерация 387.
3. Сгенерированное (`openapi/`, `frontend/src/sdk/`, `generated/ruby-sinatra/`) коммитится, `generate:check` в CI.
4. Повторный деплой не требуется: рабочий стенд 1-го проекта остаётся публичной ссылкой (шаг 1), см. «Функциональность» в приёмке.
5. Скиллы Покока остаются в `.agents/skills/` и `docs/agents/` — на раннере они доступны из репозитория; проектный `opencode.json` дополняется правами.

## Открытые вопросы

- **Автотриаж (шаг 3)**: закрыт 2026-11-30 — проверен на issue #2 (прогон 46313008263, `success`), тикеты #4–#6 с метками `ready-for-agent` он пропускает.
- **Авторевью (шаг 4)**: закрыто 2026-11-30 — на PR #8 воркфлоу стартовал (PR от приложения OpenCode прошёл проверку доверия по логину), комментарий авторевью нового прогона не запустил, замечание разобрано и превращено в регресс-защиту (`aacae61`). Счётчик бюджета по имени прогона подтверждён на учебном запросе: третий `limit_exhausted` — прогон 46427621693, вызова модели не было.
- **Авторегулярный аудит (шаг 5)**: проверить двумя ручными прогонами `opencode-audit` из основной ветки, что отчёт и вывод агента доступны (Job Summary + артефакт), что issue по находке создан один и повторный прогон дубликата не плодит. Отдельно убедиться, что при недоступном `APP_URL` в выводе видно **отсутствие данных**, а не «дефект исправлен».
