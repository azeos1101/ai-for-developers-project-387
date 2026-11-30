# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

# Сетевая часть внешних сигналов регулярного аудита («Что дальше» п. 3): сбор
# метрик приложения, коллектора ошибок и Search Console read-only GET на net/http
# (stdlib). Чистый разбор полученных описаний источников — ExternalSignals.evaluate
# в lib/external_signals.rb. Сетевые сбои, не-200 и не-JSON превращаются в статус
# unavailable с reason — наружу не бросается ничего, аудит продолжается без
# источника (стенд может стоять на старой версии без /api/metrics).
module ExternalSignals
  TIMEOUT_SECONDS = 10

  module_function

  # Полный сбор: читает переменности окружения (APP_URL, AUDIT_MODE,
  # ERROR_COLLECTOR_URL, ERROR_COLLECTOR_TOKEN, SEARCH_CONSOLE_URL,
  # SEARCH_CONSOLE_TOKEN), опрашивает источники и отдаёт результат evaluate.
  def collect(env: ENV)
    evaluate(
      app_metrics: fetch_app_metrics(app_url: env['APP_URL'], mode: env['AUDIT_MODE']),
      error_collector: fetch_json_source(url: env['ERROR_COLLECTOR_URL'],
                                         token: env['ERROR_COLLECTOR_TOKEN'],
                                         variable: 'ERROR_COLLECTOR_URL'),
      search_console: fetch_json_source(url: env['SEARCH_CONSOLE_URL'],
                                        token: env['SEARCH_CONSOLE_TOKEN'],
                                        variable: 'SEARCH_CONSOLE_URL')
    )
  end

  # Метрики приложения: режим unavailable (имитация недоступного стенда из workflow)
  # и пустой APP_URL — источник unavailable без обращения; иначе GET /api/metrics.
  def fetch_app_metrics(app_url:, mode:)
    if mode.to_s == 'unavailable'
      return { 'status' => 'unavailable', 'reason' => 'режим аудита mode=unavailable — стенд не опрашивается' }
    end
    return { 'status' => 'unavailable', 'reason' => 'переменная APP_URL не задана' } if app_url.to_s.empty?

    fetched = http_get_json("#{app_url.to_s.chomp('/')}/api/metrics")
    return fetched unless fetched['status'] == 'available'

    unless fetched['payload'].is_a?(Hash)
      return { 'status' => 'unavailable', 'reason' => 'ответ /api/metrics — не JSON-объект метрик' }
    end

    { 'status' => 'available', 'metrics' => fetched['payload'] }
  end

  # JSON-источник по готовому URL (коллектор ошибок, Search Console): пустой URL —
  # not_configured (источник не подключен — это не авария), иначе GET с опциональным
  # Bearer-токеном.
  def fetch_json_source(url:, token:, variable:)
    return { 'status' => 'not_configured', 'reason' => "переменная #{variable} не задана" } if url.to_s.empty?

    fetched = http_get_json(url, token: token)
    return fetched unless fetched['status'] == 'available'

    payload = fetched['payload']
    unless payload.is_a?(Hash) || payload.is_a?(Array)
      return { 'status' => 'unavailable', 'reason' => "ответ #{url} — не JSON-объект и не массив" }
    end

    fetched
  end

  # GET и разбор JSON: не 200 или тело не JSON — unavailable с reason.
  def http_get_json(url, token: nil)
    response = http_get(url, token: token)
    return { 'status' => 'unavailable', 'reason' => "HTTP #{response.code}" } unless response.code.to_i == 200

    { 'status' => 'available', 'payload' => JSON.parse(response.body) }
  rescue URI::InvalidURIError => e
    { 'status' => 'unavailable', 'reason' => "некорректный URL #{url}: #{e.message}" }
  rescue JSON::ParserError => e
    { 'status' => 'unavailable', 'reason' => "ответ не распарсен как JSON: #{e.message}" }
  rescue StandardError => e
    # Сетевые сбои и таймауты любого рода (DNS, refused, reset, TLS) — источник
    # недоступен; конкретнее перечислить все классы сети Ruby надёжнее не чем.
    { 'status' => 'unavailable', 'reason' => "#{e.class}: #{e.message}" }
  end

  # Сетевой запрос с явными таймаутами; за выполнение отвечает вызывающий
  # http_get_json — он же и превращает ошибки в статус unavailable.
  def http_get(url, token: nil)
    uri = URI.parse(url)
    request = Net::HTTP::Get.new(uri)
    request['Accept'] = 'application/json'
    request['Authorization'] = "Bearer #{token}" unless token.to_s.empty?
    Net::HTTP.start(uri.hostname, uri.port,
                    use_ssl: uri.scheme == 'https',
                    open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS) do |http|
      http.request(request)
    end
  end
end
