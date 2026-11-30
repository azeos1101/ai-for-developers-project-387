# frozen_string_literal: true

require 'json'

require_relative 'external_signals/collect'

# Разбор внешних сигналов регулярного аудита («Что дальше» п. 3): метрики приложения
# GET $APP_URL/api/metrics, коллектор ошибок и Search Console. evaluate — чистая
# функция: на вход распарсенные описания источников, на выход {sources:, findings:};
# сбор по сети — в lib/external_signals/collect.rb (net/http). Только стандартная
# библиотека: скрипт script/collect_external_signals.rb запускается системным
# ruby раннера без `bundle install` (тот же приём, что у AuditClassifier).
#
# Отказ внешнего источника НЕ роняет аудит: стенд мог остаться на старой версии
# без /api/metrics, а коллектор и Search Console могут быть не подключены вовсе.
# Такой источник фиксируется со статусом unavailable или not_configured и без
# находок — агент честно докладывает статусы всех трёх источников.
#
# Описания источников (вывод collect и вход evaluate), ключи — строки JSON:
#   {'status' => 'available'|'unavailable'|'not_configured', 'reason' => '…',
#    'metrics' => {…снимок Metrics…}|'payload' => {…}|'payload' => [...]}
module ExternalSignals
  module_function

  # Разбор без сети: статусы источников проходят в sources как есть, находки
  # формирует только доступный источник при превышении порога:
  #   metrics-5xx-errors            — status_5xx > 0;
  #   metrics-high-conflict-rate    — bookings_conflicts >= 5 и конфликтов больше,
  #                                   чем созданных броней (конфликтность выше успеха);
  #   error-collector-unresolved    — нерешённых событий коллектора > 0
  #                                   (счётчик в payload или сам массив событий);
  #   search-console-indexing       — indexing_errors > 0.
  def evaluate(app_metrics:, error_collector:, search_console:)
    sources = {
      'app_metrics' => source_record(app_metrics),
      'error_collector' => source_record(error_collector),
      'search_console' => source_record(search_console)
    }
    findings = metrics_findings(app_metrics) + error_collector_findings(error_collector) +
               search_console_findings(search_console)
    { 'sources' => sources, 'findings' => findings }
  end

  # Нормализованная запись источника для итоговых sources: статус, причина отказа
  # и снимок метрик, когда источник доступен.
  def source_record(source)
    record = { 'status' => source['status'].to_s }
    record['reason'] = source['reason'] if source['reason']
    record['metrics'] = source['metrics'] if source['metrics']
    record
  end

  def available?(source)
    source['status'] == 'available'
  end

  def metrics_findings(app_metrics)
    return [] unless available?(app_metrics)

    [server_errors_finding(app_metrics), conflict_rate_finding(app_metrics)].compact
  end

  def server_errors_finding(app_metrics)
    errors = app_metrics.dig('metrics', 'status_5xx').to_i
    return unless errors.positive?

    finding('metrics-5xx-errors',
            "Приложение отвечает 5xx: #{errors} серверных ошибок с запуска",
            'Метрики GET /api/metrics фиксируют status_5xx > 0 — сбои обработки запросов ' \
            'на стенде. Проверьте журнал приложения и логи контейнера.')
  end

  def conflict_rate_finding(app_metrics)
    conflicts = app_metrics.dig('metrics', 'bookings_conflicts').to_i
    created = app_metrics.dig('metrics', 'bookings_created').to_i
    return unless conflicts >= 5 && conflicts > created

    finding('metrics-high-conflict-rate',
            "Высокая конфликтность записей: конфликтов #{conflicts}, созданных броней #{created}",
            'Порог аудита: bookings_conflicts >= 5 и конфликтов больше, чем успешно ' \
            'созданных броней — большинство попыток записи упирается в занятые слоты.')
  end

  def error_collector_findings(error_collector)
    return [] unless available?(error_collector)

    payload = error_collector['payload']
    # Коллектор отвечает либо сводкой {'unresolved_count' => N, 'top_error' => '…'},
    # либо массивом нерешённых событий — тогда нерешённых ровно N = payload.length.
    summary = payload.is_a?(Hash) ? payload : {}
    unresolved = payload.is_a?(Array) ? payload.length : summary['unresolved_count'].to_i
    return [] unless unresolved.positive?

    details = summary['top_error'].to_s.empty? ? '' : ", частая: «#{summary['top_error']}»"
    [finding('error-collector-unresolved',
             "Коллектор ошибок: #{unresolved} нерешённых событий",
             "Не разобранных ошибок в коллекторе больше нуля#{details}. " \
             'Разберите события коллектора и заведите задачи по частым ошибкам.')]
  end

  def search_console_findings(search_console)
    return [] unless available?(search_console)

    payload = search_console['payload']
    summary = payload.is_a?(Hash) ? payload : {}
    errors = summary['indexing_errors'].to_i
    return [] unless errors.positive?

    affected = Array(summary['affected_urls'])
    urls = affected.empty? ? '' : " Затронутые URL: #{affected.first(5).join(', ')}."
    [finding('search-console-indexing',
             "Search Console: #{errors} ошибок индексации",
             "Поиск индексирует страницы с ошибками (indexing_errors > 0).#{urls}")]
  end

  def finding(id, title, description)
    { 'id' => id, 'title' => title, 'description' => description }
  end
end
