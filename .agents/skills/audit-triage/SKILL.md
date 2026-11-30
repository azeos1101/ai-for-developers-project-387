---
name: audit-triage
description: "Разбор прогона регулярного аудита по .audit-reports/classification.json: пять состояний lib/audit_classifier.rb, дедупликация по маркеру [audit:<id>], ссылки previous_issue и fixing_pr при регрессии, вывод в agent-output.md."
---

# Audit triage

Разбор прогона `opencode-audit` (воркфлоу или человек). Детерминированный исход уже вычислен `lib/audit_classifier.rb`; агент читает файлы каталога `.audit-reports/` — `summary.json` (доступность данных и находки), `external-signals.json` (внешние источники) и `classification.json` (`state`, `action` и готовые поля) — и действует строго по `state`. Код репозитория не меняется, pull request не открывается.

Маркер и дедупликация:

- Стабильный ключ находки — её `id` (Lighthouse или внешняя находка). Задачи аудита ищи по маркеру `[audit:<id>]` в заголовке или теле issue, открытых и закрытых.
- Тело нового issue начинается со строки `Audit key: [audit:<id>]` — без маркера следующий прогон заведёт дубликат.

Пять состояний `classification.json`:

| `state` | Действия агента |
|---|---|
| `no_data` | Зафиксируй ОТСУТСТВИЕ ДАННЫХ с `reason` (status, HTTP-код); перечисли все `unverified_open_issues` (номер, заголовок, маркер, ссылка) как не проверенные этим прогоном; новые issue не создавай. |
| `clean` | Находок нет — issue не создавай, зафиксируй оценки категорий. |
| `existing_open` | Дубликат и повторный комментарий не создавай; зафиксируй, что открытый issue `#<number>` из `existing_issue` актуален. |
| `regression` | ОДНА задача `Аудит (<id>) [регрессия]: …`; тело ОБЯЗАТЕЛЬНО ссылается на `previous_issue.url` и `fixing_pr.url`; при `fixing_pr: null` укажи, что прежний issue закрыли без PR. |
| `new_finding` | ОДНА задача `Аудит (<id>): …`; тело: маркер первой строкой, проверяемый `APP_URL`, ссылка на прогон, метрики из `summary.json`, предлагаемое действие, пометка, что решение о реализации принимает человек. |

`.audit-reports/agent-output.md` — обязательный вывод прогона (показывается на странице Actions):

- статус прогона, оценки Lighthouse по категориям, находка или «находок нет»/«данных нет», номер созданного или уже существующего issue, ссылка на прогон;
- блок статусов всех трёх внешних источников `external_sources` — `app_metrics`, `error_collector`, `search_console`, каждый со значением `available` / `not_configured` / `unavailable`, без пропусков.
