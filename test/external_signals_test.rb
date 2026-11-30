# frozen_string_literal: true

require_relative '../lib/external_signals'
require_relative 'test_helper'

# Разбор внешних сигналов регулярного аудита («Что дальше» п. 3): метрики приложения,
# коллектор ошибок и Search Console. Ожидания — из формулировки задания: незаданный
# URL — not_configured, недоступный или неответивший JSON-ом источник — unavailable,
# healthy источники без находок, и по одной находке на каждый превышенный порог
# (status_5xx > 0; bookings_conflicts >= 5 и больше bookings_created; нерешённые
# события коллектора; indexing_errors > 0). Сеть evaluate не трогает — collect без
# переменных проверяется офлайн.
class ExternalSignalsTest < Minitest::Test
  # Здоровый снимок Metrics: порогов нет — 5xx ноль, конфликтов меньше созданных.
  HEALTHY_METRICS = {
    'status' => 'available',
    'metrics' => {
      'uptime_seconds' => 3600, 'requests_total' => 40, 'status_2xx' => 34, 'status_4xx' => 6,
      'status_5xx' => 0, 'bookings_created' => 10, 'bookings_conflicts' => 4, 'validation_errors' => 2,
      'meeting_types_count' => 2, 'upcoming_bookings_count' => 6
    }
  }.freeze
  NOT_CONFIGURED = { 'status' => 'not_configured', 'reason' => 'переменная не задана' }.freeze
  UNAVAILABLE = { 'status' => 'unavailable', 'reason' => 'HTTP 503' }.freeze

  def test_unconfigured_sources_are_not_configured_without_findings
    result = evaluate(HEALTHY_METRICS, NOT_CONFIGURED, NOT_CONFIGURED)

    statuses = result.fetch('sources').transform_values { |source| source.fetch('status') }

    assert_equal({ 'app_metrics' => 'available', 'error_collector' => 'not_configured',
                   'search_console' => 'not_configured' }, statuses)
    assert_empty result.fetch('findings')
  end

  def test_unavailable_sources_stay_without_findings
    result = evaluate(UNAVAILABLE, UNAVAILABLE, UNAVAILABLE)

    statuses = result.fetch('sources').transform_values { |source| source.fetch('status') }

    assert_equal({ 'app_metrics' => 'unavailable', 'error_collector' => 'unavailable',
                   'search_console' => 'unavailable' }, statuses)
    assert_empty result.fetch('findings')
  end

  def test_healthy_sources_below_thresholds_produce_no_findings
    result = evaluate(HEALTHY_METRICS, available_collector(0), available_console(0))

    assert_equal(%w[available available available],
                 result.fetch('sources').values.map { |source| source.fetch('status') })
    assert_empty result.fetch('findings')
  end

  def test_conflicts_equal_to_created_do_not_breach_the_threshold
    # Ровно порог по границе: 5 конфликтов при 5 созданных броней — «не больше»,
    # находки нет (порог: conflicts >= 5 И conflicts > created).
    metrics = HEALTHY_METRICS.merge(
      'metrics' => HEALTHY_METRICS['metrics'].merge('bookings_conflicts' => 5, 'bookings_created' => 5)
    )

    assert_empty evaluate(metrics, NOT_CONFIGURED, NOT_CONFIGURED).fetch('findings')
  end

  def test_server_errors_in_metrics_produce_finding
    metrics = HEALTHY_METRICS.merge('metrics' => HEALTHY_METRICS['metrics'].merge('status_5xx' => 2))

    findings = evaluate(metrics, NOT_CONFIGURED, NOT_CONFIGURED).fetch('findings')

    assert_equal(['metrics-5xx-errors'], findings.map { |finding| finding.fetch('id') })
  end

  def test_high_conflict_rate_produces_finding
    metrics = HEALTHY_METRICS.merge(
      'metrics' => HEALTHY_METRICS['metrics'].merge('bookings_conflicts' => 6, 'bookings_created' => 2)
    )

    findings = evaluate(metrics, NOT_CONFIGURED, NOT_CONFIGURED).fetch('findings')

    assert_equal(['metrics-high-conflict-rate'], findings.map { |finding| finding.fetch('id') })
  end

  def test_unresolved_collector_summary_produces_finding
    collector = available_collector(3).merge('payload' => { 'unresolved_count' => 3, 'top_error' => 'NoMethodError' })

    findings = evaluate(HEALTHY_METRICS, collector, NOT_CONFIGURED).fetch('findings')

    assert_equal(['error-collector-unresolved'], findings.map { |finding| finding.fetch('id') })
  end

  def test_unresolved_events_array_counts_events
    collector = { 'status' => 'available', 'payload' => [{ 'id' => 'e1' }, { 'id' => 'e2' }] }

    findings = evaluate(HEALTHY_METRICS, collector, NOT_CONFIGURED).fetch('findings')

    assert_equal(['error-collector-unresolved'], findings.map { |finding| finding.fetch('id') })
  end

  def test_search_console_indexing_errors_produce_finding
    console = { 'status' => 'available',
                'payload' => { 'indexing_errors' => 4, 'affected_urls' => ['/events', '/booking'] } }

    findings = evaluate(HEALTHY_METRICS, NOT_CONFIGURED, console).fetch('findings')

    assert_equal(['search-console-indexing'], findings.map { |finding| finding.fetch('id') })
  end

  def test_collect_without_configuration_never_touches_the_network
    env = { 'APP_URL' => '', 'AUDIT_MODE' => 'live', 'ERROR_COLLECTOR_URL' => '',
            'SEARCH_CONSOLE_URL' => '' }

    result = ExternalSignals.collect(env: env)

    statuses = result.fetch('sources').transform_values { |source| source.fetch('status') }

    assert_equal({ 'app_metrics' => 'unavailable', 'error_collector' => 'not_configured',
                   'search_console' => 'not_configured' }, statuses)
    assert_empty result.fetch('findings')
  end

  def test_collect_in_unavailable_mode_skips_the_stand
    env = { 'APP_URL' => 'https://stand.example.com', 'AUDIT_MODE' => 'unavailable',
            'ERROR_COLLECTOR_URL' => '', 'SEARCH_CONSOLE_URL' => '' }

    result = ExternalSignals.collect(env: env)

    assert_equal 'unavailable', result.fetch('sources').fetch('app_metrics').fetch('status')
    assert_empty result.fetch('findings')
  end

  private

  def evaluate(app_metrics, error_collector, search_console)
    ExternalSignals.evaluate(app_metrics: app_metrics, error_collector: error_collector,
                             search_console: search_console)
  end

  def available_collector(unresolved)
    { 'status' => 'available', 'payload' => { 'unresolved_count' => unresolved, 'top_error' => '' } }
  end

  def available_console(indexing_errors)
    { 'status' => 'available', 'payload' => { 'indexing_errors' => indexing_errors, 'affected_urls' => [] } }
  end
end
