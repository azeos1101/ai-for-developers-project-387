# frozen_string_literal: true

# Метрики процесса для GET /api/metrics (модель Metrics контракта main.tsp): счётчики
# запросов и отказов с момента запуска процесса плюс состояние хранилища на момент
# снимка. Инкремент под Mutex — параллельные запросы не должны терять счета.
# Запросы к самому эндпоинту не изменяют счётчики, чтобы опрос мониторингом не
# искажал метрики (README, регулярный аудит). reset! — фикстура rack-тестов,
# как Store#reset!: каждый тест начинает с нулевых счётчиков.
class Metrics
  # Сам эндпоинт метрик: его опрос не участвует в requests_total и status_*.
  SELF_PATH = '/api/metrics'
  # Бронирование: доменные счётчики привязаны к маршруту контракта (спецификация #19).
  BOOKINGS_PATH = '/api/bookings'

  def initialize(clock: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) })
    @clock = clock
    @started_at = @clock.call
    @mutex = Mutex.new
    @counters = zero_counters
  end

  # Один обработанный ответ /api/*: общий счётчик и категория по коду ответа.
  def record_response(status:, path:, method:)
    return if path == SELF_PATH

    @mutex.synchronize do
      @counters[:requests_total] += 1
      bucket = status_bucket(status)
      @counters[bucket] += 1 if bucket
      record_domain_counters(status: status, path: path, method: method)
    end
  end

  # Снимок счётчиков с состоянием хранилища на момент вызова — ровно поля модели
  # Metrics (целые неотрицательные значения, JSON сериализует роут приложения).
  def snapshot(meeting_types_count:, upcoming_bookings_count:)
    @mutex.synchronize do
      @counters.merge(
        uptime_seconds: (@clock.call - @started_at).to_i,
        meeting_types_count: meeting_types_count,
        upcoming_bookings_count: upcoming_bookings_count
      )
    end
  end

  # Обнуление счётчиков для изоляции rack-тестов; uptime_seconds принадлежит
  # процессу и не обнуляется — контракт требует только неотрицательности.
  def reset!
    @mutex.synchronize { @counters = zero_counters }
  end

  private

  # Доменные счётчики выводятся из комбинации метода, пути и статуса контракта:
  # 201 POST /api/bookings — бронь создана, 409 на /api/bookings — пересечение
  # интервалов, 422 на любом маршруте — отказ по формату или доменным правилам.
  # Вызывать только под @mutex.
  def record_domain_counters(status:, path:, method:)
    @counters[:bookings_created] += 1 if status == 201 && method == 'POST' && path == BOOKINGS_PATH
    @counters[:bookings_conflicts] += 1 if status == 409 && path == BOOKINGS_PATH
    @counters[:validation_errors] += 1 if status == 422
  end

  def zero_counters
    {
      requests_total: 0,
      status_2xx: 0,
      status_4xx: 0,
      status_5xx: 0,
      bookings_created: 0,
      bookings_conflicts: 0,
      validation_errors: 0
    }
  end

  # Категории кодов из модели Metrics; 3xx не отслеживается — алерты аудита
  # смотрят на 2xx/4xx/5xx.
  def status_bucket(status)
    case status
    when 200..299 then :status_2xx
    when 400..499 then :status_4xx
    when 500..599 then :status_5xx
    end
  end
end
