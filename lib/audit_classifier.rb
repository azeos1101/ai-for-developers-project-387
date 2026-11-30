# frozen_string_literal: true

# Детерминированный разбор сводки регулярного аудита до решений агента
# (доп. задание шага 5, внешние сигналы — «Что дальше» п. 3): различает повторное
# появление исправленной проблемы (регрессию) и отсутствие данных аудита. Вход —
# распарсенные JSON-хеши: summary (`.audit-reports/summary.json`), массив issue
# (`gh issue list --state all --json number,title,state,url,closedAt,body`), массив
# смерженных PR
# (`gh pr list --state merged --json number,title,url,mergedAt,body,closingIssuesReferences`)
# и необязательные external_signals (`.audit-reports/external-signals.json`): их
# находки объединяются с lighthouse-находками по тем же `[audit:<id>]` (дедупликация
# по id), а в результат добавляется блок `external_sources` со статусами источников.
# Результат — один из пяти состояний: `no_data` (данных нет — это НЕ подтверждает,
# что прошлые находки исправлены), `clean` (данные есть, находок нет),
# `existing_open` (открытая задача по `[audit:<id>]` уже есть), `regression`
# (находка вернулась после закрытия issue — с ссылкой на прежний issue и
# исправляющий PR) и `new_finding` (задач по `[audit:<id>]` не было вовсе).
# Задачи аудита находятся по маркеру `[audit:<id>]` в заголовке или теле issue.
# Используется только стандартная библиотека — скрипт запускается системным
# ruby раннера без `bundle install`.
class AuditClassifier
  # Стабильный маркер задачи аудита: `[audit:<id>]` в заголовке или теле (шаг 5).
  AUDIT_MARKER = /\[audit:([a-z0-9][a-z0-9-]*)\]/i
  # Порядок и ключи блока external_sources.
  EXTERNAL_SOURCE_KEYS = %w[app_metrics error_collector search_console].freeze

  def self.classify(summary:, issues:, merged_prs:, external_signals: nil)
    new(summary: summary, issues: issues, merged_prs: merged_prs, external_signals: external_signals).classify
  end

  def initialize(summary:, issues:, merged_prs:, external_signals: nil)
    @summary = summary
    @issues = issues
    @merged_prs = merged_prs
    @external_signals = external_signals
  end

  def classify
    return with_external_sources(no_data_result) if summary['data_available'] == false

    with_external_sources(classify_available_data)
  end

  private

  attr_reader :summary, :issues, :merged_prs, :external_signals

  # Данные есть: находки основной сводки идут первыми, внешние — после; находка
  # с уже встреченным id (дефект от обоих источников) разбирается один раз,
  # по первой, и проходит через тот же маркер [audit:<id>].
  def classify_available_data
    external = external_signals ? Array(external_signals['findings']) : []
    findings = (Array(summary['findings']) + external).uniq { |finding| finding['id'].to_s }
    return { state: 'clean', action: 'none' } if findings.empty?

    classify_finding(findings.first)
  end

  # Статусы трёх внешних источников (available / not_configured / unavailable) —
  # их агент обязан отразить в agent-output.md. Без внешних сигналов результат прежний.
  def with_external_sources(result)
    return result unless external_signals

    sources = external_signals['sources'] || {}
    statuses = EXTERNAL_SOURCE_KEYS.to_h do |key|
      [key.to_sym, (sources[key] || {})['status'] || 'not_configured']
    end
    result.merge(external_sources: statuses)
  end

  def classify_finding(finding)
    related = related_issues(finding['id'].to_s)
    open_issue = related.find { |issue| open_issue?(issue) }
    return existing_open_result(finding, open_issue) if open_issue

    closed = related.reject { |issue| open_issue?(issue) }
    return regression_result(finding, most_recent_closed(closed)) unless closed.empty?

    { state: 'new_finding', action: 'create_issue', audit_key: finding['id'].to_s, finding: finding }
  end

  def related_issues(audit_id)
    issues.select { |issue| audit_key_in(issue).to_s.casecmp?(audit_id) }
  end

  # Отсутствие данных фиксируется ОТДЕЛЬНО от «дефектов нет»: список открытых
  # задач аудита остаётся непроверенным, пока стенд не ответит.
  def no_data_result
    {
      state: 'no_data',
      action: 'report_no_data',
      reason: "status=#{summary['status']} http_code=#{summary['http_code']}",
      unverified_open_issues: unverified_open_issues
    }
  end

  def unverified_open_issues
    issues.filter_map do |issue|
      audit_key = audit_key_in(issue)
      next unless audit_key && open_issue?(issue)

      { number: issue['number'], title: issue['title'], audit_key: audit_key, url: issue['url'] }
    end
  end

  def existing_open_result(finding, issue)
    {
      state: 'existing_open',
      action: 'skip_duplicate',
      audit_key: finding['id'].to_s,
      finding: finding,
      existing_issue: { number: issue['number'], title: issue['title'], url: issue['url'] }
    }
  end

  def regression_result(finding, previous)
    {
      state: 'regression',
      action: 'create_regression_issue',
      audit_key: finding['id'].to_s,
      finding: finding,
      previous_issue: previous_issue(previous),
      fixing_pr: fixing_pr(previous['number'].to_i)
    }
  end

  def previous_issue(previous)
    { number: previous['number'], title: previous['title'], url: previous['url'], closed_at: previous['closedAt'] }
  end

  def most_recent_closed(closed_issues)
    closed_issues.max_by { |issue| [issue['closedAt'].to_s, issue['number'].to_i] }
  end

  # Самый свежий смерженный PR, ссылающийся на закрытый issue (`#<number>` в
  # заголовке/теле или closingIssuesReferences). nil — issue закрыли без PR.
  def fixing_pr(issue_number)
    references = merged_prs.select { |pull_request| pr_references_issue?(pull_request, issue_number) }
    pr = references.max_by { |candidate| [candidate['mergedAt'].to_s, candidate['number'].to_i] }
    return nil unless pr

    { number: pr['number'], title: pr['title'], url: pr['url'], merged_at: pr['mergedAt'] }
  end

  def pr_references_issue?(pull_request, number)
    return true if /##{number}(?!\d)/.match?("#{pull_request['title']}\n#{pull_request['body']}")

    Array(pull_request['closingIssuesReferences']).any? { |ref| ref['number'].to_i == number }
  end

  def audit_key_in(issue)
    match = AUDIT_MARKER.match("#{issue['title']}\n#{issue['body']}")
    match && match[1]
  end

  # gh отдаёт state в верхнем регистре (`OPEN`/`CLOSED`) — сравнение без учёта регистра.
  def open_issue?(issue)
    issue['state'].to_s.casecmp?('open')
  end
end
