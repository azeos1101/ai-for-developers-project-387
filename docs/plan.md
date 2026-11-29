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

**2026-11-30: шаг 3 🟡 (автотриаж подготовлен, впереди цикл по issue):**
- создан `.github/workflows/opencode-triage.yml`: событие `issues` с `types: [opened]`, инструкция разбора в `prompt` (скилл `triage`: чтение `AGENTS.md`/`GLOSSARY.md`/`docs/agents/`, сверка с кодом, вопросы по трём сценариям, валидации, контракту и UI, метка `needs-info`/`needs-triage` через `gh`, код не менять, PR не открывать);
- фильтры: не бот, доверенный автор `OWNER/MEMBER/COLLABORATOR`, пропуск подготовленных тикетов по меткам `ready-for-agent` / `ready-for-human` / `wontfix`; `timeout-minutes: 15`, `concurrency` по номеру issue, права `contents: read` / `id-token: write` / `issues: write` / `pull-requests: read`, OIDC-шаг и `GH_TOKEN` как в `opencode.yml`;
- `README.md` дополнен строкой в таблице воркфлоу и подразделом «Автотриаж обращений (`opencode-triage.yml`)»;
- **осталось:** создать issue «тема и заметка к звонку» словами пользователя, разобрать его (`/oc` по скиллу `triage` и/или автотриаж), ответить на вопросы, `to-spec` → `to-tickets` (три сценария), подтвердить согласованный объём комментарием в исходном issue; проверить автотриаж на новом обращении и что готовые тикеты он пропускает.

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

- **Автотриаж (шаг 3)**: проверить `opencode-triage.yml` на свежем обращении, созданном вручную из интерфейса (issue, созданный токеном Actions или приложением, обычно не запускает `issues`-воркфлоу), и убедиться, что тикеты от `to-tickets` с метками `ready-for-agent`/`ready-for-human`/`wontfix` он пропускает.
- **Авторевью (шаг 4)**: убедиться, что PR/комментарии от приложения OpenCode корректно проходят проверку доверия (`permission: none` у App — тогда для авторевью использовать CLI, как в эталоне).
