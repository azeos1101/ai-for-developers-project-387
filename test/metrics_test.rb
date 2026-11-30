# frozen_string_literal: true

require_relative 'test_helper'

# GET /api/metrics (модель Metrics контракта, «Что дальше» п. 3): счётчики запросов
# и отказов с момента запуска процесса. Ожидаемые значения — из контракта и README:
# 201 на POST /api/bookings поднимает bookings_created и status_2xx, 409 —
# bookings_conflicts и status_4xx, 422 — validation_errors и status_4xx. Опрос
# самого /api/metrics счётчики не изменяет, POST на нём — 405 с Allow: GET (матрица
# API_METHODS_BY_PATH). Тело ответа сверяет комитет по openapi/openapi.yaml.
class MetricsTest < Minitest::Test
  include Rack::Test::Methods

  MOSCOW_UTC_OFFSET = 3 * 3600

  # Нулевые счётчики на свежем процессе (после reset!): ровно поля Metrics, кроме
  # uptime_seconds — он зависит от момента прогона и проверяется отдельно.
  ZERO_COUNTERS = {
    'requests_total' => 0,
    'status_2xx' => 0,
    'status_4xx' => 0,
    'status_5xx' => 0,
    'bookings_created' => 0,
    'bookings_conflicts' => 0,
    'validation_errors' => 0,
    'meeting_types_count' => 0,
    'upcoming_bookings_count' => 0
  }.freeze
  # После типа встречи (POST 201) и успешной брони (POST 201): requests_total=2,
  # status_2xx=2, bookings_created=1; снимок хранилища — 1 тип и 1 предстоящая бронь.
  AFTER_BOOKING = ZERO_COUNTERS.merge(
    'requests_total' => 2, 'status_2xx' => 2, 'bookings_created' => 1,
    'meeting_types_count' => 1, 'upcoming_bookings_count' => 1
  ).freeze
  # То же, но вторая попытка на тот же слот получила 409: статус-категория 4xx и
  # bookings_conflicts выросли, бронь не создана.
  AFTER_CONFLICT = AFTER_BOOKING.merge(
    'requests_total' => 3, 'status_4xx' => 1, 'bookings_conflicts' => 1
  ).freeze
  # Тип встречи (201) и отказ брони по доменному правилу (422): validation_errors
  # и status_4xx по одному, броней нет.
  AFTER_VALIDATION_REJECTION = ZERO_COUNTERS.merge(
    'requests_total' => 2, 'status_2xx' => 1, 'status_4xx' => 1,
    'validation_errors' => 1, 'meeting_types_count' => 1
  ).freeze

  def app = VALIDATED_APP

  def setup
    App.settings.store.reset!
    App.settings.metrics.reset!
  end

  def test_fresh_counters_are_all_zero
    body = fetch_metrics

    assert_equal ZERO_COUNTERS, body.except('uptime_seconds')
    assert_operator body.fetch('uptime_seconds'), :>=, 0
  end

  def test_booking_creation_increments_bookings_created_and_status_2xx
    create_consult_type
    post_json '/api/bookings', booking_input

    assert_equal 201, last_response.status

    counters = fetch_metrics
    polled_again = fetch_metrics

    assert_equal AFTER_BOOKING, counters.except('uptime_seconds')
    # Опрос эндпоинта мониторингом не изменяет счётчики.
    assert_equal counters, polled_again
  end

  def test_conflict_increments_bookings_conflicts_and_status_4xx
    create_consult_type
    post_json '/api/bookings', booking_input(start: '10:00')

    assert_equal 201, last_response.status

    post_json '/api/bookings', booking_input(start: '10:00')

    assert_equal 409, last_response.status

    body = fetch_metrics

    assert_equal AFTER_CONFLICT, body.except('uptime_seconds')
  end

  def test_rejected_booking_increments_validation_errors_and_status_4xx
    create_consult_type
    post_json '/api/bookings', booking_input(date: '2020-01-01')

    assert_equal 422, last_response.status

    body = fetch_metrics

    assert_equal AFTER_VALIDATION_REJECTION, body.except('uptime_seconds')
  end

  def test_post_on_metrics_is_method_not_allowed_without_counting
    post '/api/metrics'

    assert_equal 405, last_response.status
    assert_equal 'GET', last_response.headers['Allow']

    body = fetch_metrics

    assert_equal ZERO_COUNTERS, body.except('uptime_seconds')
  end

  private

  def fetch_metrics
    get '/api/metrics'

    assert_equal 200, last_response.status

    JSON.parse(last_response.body)
  end

  def create_consult_type
    post_json '/api/meeting-types', { id: 'consult', name: 'Консультация', description: '', duration: 60 }

    assert_equal 201, last_response.status
  end

  # Корректный BookingInput на слот +2 дней в 10:00 (тот же приём, что в
  # BookingsCreateTest: день на +2 всегда в окне и не в прошлом).
  def booking_input(**overrides)
    {
      meeting_type_id: 'consult',
      name: 'Иван',
      email: 'ivan@example.com',
      date: moscow_date(2),
      start: '10:00'
    }.merge(overrides)
  end

  def moscow_date(offset)
    ((Time.now.getutc + MOSCOW_UTC_OFFSET) + (offset * 24 * 3600)).strftime('%Y-%m-%d')
  end
end
