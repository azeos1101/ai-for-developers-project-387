# frozen_string_literal: true

require_relative '../lib/audit_classifier'
require_relative 'test_helper'

# Фикстуры в форме JSON выгрузок gh (`issue list`/`pr list`) — вход классификатора
# на реальном прогоне `opencode-audit`.
module AuditClassifierFixtures
  OPEN_CONTRAST_ISSUE = {
    'number' => 9,
    'title' => 'Аудит (color-contrast): низкий контраст кнопки',
    'state' => 'OPEN',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/issues/9',
    'closedAt' => nil,
    'body' => "Audit key: [audit:color-contrast]\nНарушение контраста на стенде."
  }.freeze
  CLOSED_CONTRAST_ISSUE = {
    'number' => 9,
    'title' => 'Аудит (color-contrast): нарушение контраста кнопки',
    'state' => 'CLOSED',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/issues/9',
    'closedAt' => '2026-10-01T09:00:00Z',
    'body' => 'Audit key: [audit:color-contrast]'
  }.freeze
  EARLIER_CLOSED_CONTRAST_ISSUE = CLOSED_CONTRAST_ISSUE.merge('number' => 4,
                                                              'closedAt' => '2026-09-02T09:00:00Z').freeze
  OPEN_META_DESCRIPTION_ISSUE = {
    'number' => 12,
    'title' => 'Аудит (meta-description): нет meta description',
    'state' => 'OPEN',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/issues/12',
    'closedAt' => nil,
    'body' => "Audit key: [audit:meta-description]\nСтранице не хватает описания."
  }.freeze
  PLAIN_OPEN_ISSUE = {
    'number' => 5, 'title' => 'Поддержка тёмной темы', 'state' => 'OPEN',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/issues/5',
    'closedAt' => nil, 'body' => 'Обычная задача без маркера аудита.'
  }.freeze
  CONTRAST_FINDING = {
    'id' => 'color-contrast', 'score' => 0,
    'title' => 'Background and foreground colors have a sufficient contrast ratio'
  }.freeze
  META_DESCRIPTION_FINDING = {
    'id' => 'meta-description', 'title' => 'Document has a meta description', 'score' => 0
  }.freeze
  NO_DATA_SUMMARY = {
    'data_available' => false, 'status' => 'unavailable', 'http_code' => '503', 'findings' => []
  }.freeze
  CONTRAST_SUMMARY = { 'data_available' => true, 'status' => 'available', 'findings' => [CONTRAST_FINDING] }.freeze
  META_SUMMARY = { 'data_available' => true, 'status' => 'available', 'findings' => [META_DESCRIPTION_FINDING] }.freeze
  FIXING_PR = {
    'number' => 10, 'title' => 'feat: контраст кнопки записи (#9)',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/pull/10',
    'mergedAt' => '2026-11-11T12:00:00Z', 'body' => 'Исправляет контраст. Closes #9',
    'closingIssuesReferences' => [{ 'number' => 9 }]
  }.freeze
  OLDER_REFERENCE_PR = FIXING_PR.merge('number' => 12, 'title' => 'docs: заметки по контрасту',
                                       'mergedAt' => '2026-11-05T10:00:00Z', 'body' => 'Отсылка: #9').freeze
  PR_FOR_OTHER_ISSUE = FIXING_PR.merge('number' => 8, 'title' => 'fix: палитра бэкенда (#4)',
                                       'body' => 'Closes #4', 'mergedAt' => '2026-09-03T10:00:00Z').freeze
  PR_WITHOUT_REFS = {
    'number' => 7, 'title' => 'chore: зависимости', 'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/pull/7',
    'mergedAt' => '2026-11-12T10:00:00Z', 'body' => 'Никаких ссылок на issue аудита.'
  }.freeze
  # Внешние сигналы («Что дальше» п. 3): вывод script/collect_external_signals.rb —
  # стенд с 5xx доступен, коллектор и Search Console не подключены.
  METRICS_5XX_FINDING = {
    'id' => 'metrics-5xx-errors', 'title' => 'Приложение отвечает 5xx: 2 серверные ошибки с запуска',
    'description' => 'Метрики GET /api/metrics фиксируют status_5xx > 0.'
  }.freeze
  EXTERNAL_SIGNALS_5XX = {
    'sources' => {
      'app_metrics' => { 'status' => 'available', 'metrics' => { 'status_5xx' => 2 } },
      'error_collector' => { 'status' => 'not_configured', 'reason' => 'переменная ERROR_COLLECTOR_URL не задана' },
      'search_console' => { 'status' => 'not_configured', 'reason' => 'переменная SEARCH_CONSOLE_URL не задана' }
    },
    'findings' => [METRICS_5XX_FINDING]
  }.freeze
  EXTERNAL_SOURCES_5XX = { app_metrics: 'available', error_collector: 'not_configured',
                           search_console: 'not_configured' }.freeze
  CLEAN_SUMMARY = { 'data_available' => true, 'status' => 'available', 'findings' => [] }.freeze
  CLOSED_5XX_ISSUE = {
    'number' => 15, 'title' => 'Аудит (metrics-5xx-errors): 5xx на стенде', 'state' => 'CLOSED',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/issues/15',
    'closedAt' => '2026-11-10T09:00:00Z', 'body' => 'Audit key: [audit:metrics-5xx-errors]'
  }.freeze
  CLOSED_5XX_FIXING_PR = {
    'number' => 16, 'title' => 'fix: таймаут соединения к хранилищу (#15)',
    'url' => 'https://github.com/azeos1101/ai-for-developers-project-387/pull/16',
    'mergedAt' => '2026-11-11T12:00:00Z', 'body' => 'Closes #15',
    'closingIssuesReferences' => [{ 'number' => 15 }]
  }.freeze
  # Ожидаемый разбор внешней находки, вернувшейся после исправления: те же ссылки
  # на прежний issue и исправляющий PR, что у lighthouse-регрессий.
  EXPECTED_EXTERNAL_REGRESSION = {
    state: 'regression', action: 'create_regression_issue', audit_key: 'metrics-5xx-errors',
    previous_issue: { number: 15, title: CLOSED_5XX_ISSUE['title'], url: CLOSED_5XX_ISSUE['url'],
                      closed_at: '2026-11-10T09:00:00Z' },
    fixing_pr: { number: 16, title: CLOSED_5XX_FIXING_PR['title'], url: CLOSED_5XX_FIXING_PR['url'],
                 merged_at: '2026-11-11T12:00:00Z' },
    external_sources: EXTERNAL_SOURCES_5XX
  }.freeze
end

# Детерминированный разбор сводки аудита (доп. задание шага 5): пять состояний —
# no_data (отсутствие данных НЕ подтверждает исправление прошлых находок), clean,
# existing_open, regression (повтор после закрытия issue, с ссылкой на прежний
# issue и исправляющий PR) и new_finding. Ожидания — из формулировки задания.
class AuditClassifierTest < Minitest::Test
  include AuditClassifierFixtures

  def test_no_data_keeps_open_audit_issues_unverified
    closed_before_fix = CLOSED_CONTRAST_ISSUE.merge('number' => 3)
    result = classify(NO_DATA_SUMMARY, [OPEN_CONTRAST_ISSUE, closed_before_fix, PLAIN_OPEN_ISSUE], [])
    open_numbers = result[:unverified_open_issues].map { |issue| issue[:number] }
    expected_issue = { number: 9, title: OPEN_CONTRAST_ISSUE['title'],
                       audit_key: 'color-contrast', url: OPEN_CONTRAST_ISSUE['url'] }

    assert_equal({ state: 'no_data', action: 'report_no_data', reason: 'status=unavailable http_code=503' },
                 result.slice(:state, :action, :reason))
    assert_equal [9], open_numbers
    assert_equal [expected_issue], result[:unverified_open_issues]
  end

  def test_clean_when_data_available_and_no_findings
    result = classify({ 'data_available' => true, 'status' => 'available', 'findings' => [] }, [PLAIN_OPEN_ISSUE], [])

    assert_equal({ state: 'clean', action: 'none' }, result)
  end

  def test_existing_open_issue_is_skipped_as_duplicate
    result = classify(META_SUMMARY, [OPEN_META_DESCRIPTION_ISSUE], [])

    assert_equal({ state: 'existing_open', action: 'skip_duplicate', audit_key: 'meta-description' },
                 result.slice(:state, :action, :audit_key))
    assert_equal({ number: 12, title: OPEN_META_DESCRIPTION_ISSUE['title'], url: OPEN_META_DESCRIPTION_ISSUE['url'] },
                 result[:existing_issue])
  end

  def test_regression_links_freshest_closed_issue_and_its_merged_pr
    result = classify(CONTRAST_SUMMARY, [EARLIER_CLOSED_CONTRAST_ISSUE, CLOSED_CONTRAST_ISSUE],
                      [PR_FOR_OTHER_ISSUE, OLDER_REFERENCE_PR, FIXING_PR])

    assert_equal({ state: 'regression', action: 'create_regression_issue', audit_key: 'color-contrast' },
                 result.slice(:state, :action, :audit_key))
    assert_equal({ number: 9, title: CLOSED_CONTRAST_ISSUE['title'], url: CLOSED_CONTRAST_ISSUE['url'],
                   closed_at: '2026-10-01T09:00:00Z' }, result[:previous_issue])
    assert_equal({ number: 10, title: FIXING_PR['title'], url: FIXING_PR['url'], merged_at: '2026-11-11T12:00:00Z' },
                 result[:fixing_pr])
  end

  def test_regression_without_fixing_pr_keeps_previous_issue
    result = classify(CONTRAST_SUMMARY, [CLOSED_CONTRAST_ISSUE], [PR_WITHOUT_REFS])

    assert_equal({ state: 'regression', action: 'create_regression_issue' }, result.slice(:state, :action))
    assert_equal 9, result[:previous_issue][:number]
    assert_nil result[:fixing_pr]
  end

  def test_new_finding_when_no_issue_ever_referenced_the_audit_key
    result = classify(META_SUMMARY, [PLAIN_OPEN_ISSUE], [])

    assert_equal({ state: 'new_finding', action: 'create_issue', audit_key: 'meta-description' },
                 result.slice(:state, :action, :audit_key))
    assert_equal 'meta-description', result[:finding]['id']
  end

  # --- внешние сигналы («Что дальше» п. 3): 4-й необязательный вход ---

  def test_external_signals_absent_keeps_previous_result_shape
    result = classify(CONTRAST_SUMMARY, [OPEN_CONTRAST_ISSUE], [])

    assert_equal({ state: 'existing_open', action: 'skip_duplicate', audit_key: 'color-contrast' },
                 result.slice(:state, :action, :audit_key))
    refute result.key?(:external_sources)
  end

  def test_external_finding_becomes_new_finding_when_lighthouse_is_clean
    result = AuditClassifier.classify(summary: CLEAN_SUMMARY, issues: [], merged_prs: [],
                                      external_signals: EXTERNAL_SIGNALS_5XX)

    assert_equal({ state: 'new_finding', action: 'create_issue', audit_key: 'metrics-5xx-errors' },
                 result.slice(:state, :action, :audit_key))
    assert_equal METRICS_5XX_FINDING, result[:finding]
    assert_equal EXTERNAL_SOURCES_5XX, result[:external_sources]
  end

  def test_lighthouse_finding_keeps_priority_over_external_findings
    result = AuditClassifier.classify(summary: CONTRAST_SUMMARY, issues: [], merged_prs: [],
                                      external_signals: EXTERNAL_SIGNALS_5XX)

    assert_equal 'color-contrast', result[:audit_key]
    assert_equal CONTRAST_FINDING, result[:finding]
    assert_equal EXTERNAL_SOURCES_5XX, result[:external_sources]
  end

  def test_same_id_from_both_sources_is_classified_once
    duplicate_signals = EXTERNAL_SIGNALS_5XX.merge(
      'findings' => [META_DESCRIPTION_FINDING.merge('description' => 'внешний дубль'), METRICS_5XX_FINDING]
    )

    result = AuditClassifier.classify(summary: META_SUMMARY, issues: [], merged_prs: [],
                                      external_signals: duplicate_signals)

    assert_equal({ state: 'new_finding', action: 'create_issue', audit_key: 'meta-description' },
                 result.slice(:state, :action, :audit_key))
    assert_equal META_DESCRIPTION_FINDING, result[:finding]
  end

  def test_external_finding_after_fixed_issue_is_a_regression
    result = AuditClassifier.classify(summary: CLEAN_SUMMARY, issues: [CLOSED_5XX_ISSUE],
                                      merged_prs: [CLOSED_5XX_FIXING_PR],
                                      external_signals: EXTERNAL_SIGNALS_5XX)

    assert_equal EXPECTED_EXTERNAL_REGRESSION,
                 result.slice(:state, :action, :audit_key, :previous_issue, :fixing_pr, :external_sources)
  end

  def test_no_data_still_lists_external_source_statuses
    result = AuditClassifier.classify(summary: NO_DATA_SUMMARY, issues: [OPEN_CONTRAST_ISSUE], merged_prs: [],
                                      external_signals: EXTERNAL_SIGNALS_5XX)

    assert_equal 'no_data', result[:state]
    assert_equal EXTERNAL_SOURCES_5XX, result[:external_sources]
  end

  private

  def classify(summary, issues, merged_prs)
    AuditClassifier.classify(summary: summary, issues: issues, merged_prs: merged_prs)
  end
end
