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

  private

  def classify(summary, issues, merged_prs)
    AuditClassifier.classify(summary: summary, issues: issues, merged_prs: merged_prs)
  end
end
