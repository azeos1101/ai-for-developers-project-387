# frozen_string_literal: true

require_relative 'test_helper'

# POST /api/bookings и GET /api/bookings — необязательные тема и заметка (спецификация #3,
# тикет #4). Основной сценарий: значения обрезаются по краям, внутренние переносы строк
# сохраняются, граничные длины 120/500 принимаются. Соседний: без полей, пустые строки и
# строки из пробелов дают "". Успешные ответы идут через VALIDATED_APP (запрос и ответ по
# openapi/openapi.yaml); негативные — через RESPONSE_ONLY_APP, чтобы RequestValidation не
# отбил тело до приложения (согласование #22).
class BookingsTopicNoteTest < Minitest::Test
  include Rack::Test::Methods

  MOSCOW_UTC_OFFSET = 3 * 3600
  TOPIC = 'Подготовка к созвону'
  NOTE = "Первая строка\nВторая строка"

  def app = VALIDATED_APP

  def setup
    App.settings.store.reset!
    create_consult_type
  end

  def test_topic_and_note_are_saved_trimmed
    post_booking(topic: "  #{TOPIC}  ", note: "  Первая строка\nВторая строка  ")

    assert_equal 201, last_response.status

    text_fields_equal(JSON.parse(last_response.body), topic: TOPIC, note: NOTE)
  end

  def test_topic_and_note_are_returned_by_list
    book_with_text

    get '/api/bookings'

    assert_equal 200, last_response.status

    text_fields_equal(JSON.parse(last_response.body).first, topic: TOPIC, note: NOTE)
  end

  def test_topic_and_note_at_max_length_are_accepted
    topic = 'т' * 120
    note = 'n' * 500

    post_booking(topic: topic, note: note)

    assert_equal 201, last_response.status

    text_fields_equal(JSON.parse(last_response.body), topic: topic, note: note)
  end

  def test_booking_without_topic_and_note_returns_empty_strings
    post_booking

    assert_equal 201, last_response.status

    text_fields_equal(JSON.parse(last_response.body), topic: '', note: '')
  end

  def test_list_returns_empty_strings_for_booking_without_fields
    post_booking

    get '/api/bookings'

    assert_equal 200, last_response.status

    text_fields_equal(JSON.parse(last_response.body).first, topic: '', note: '')
  end

  def test_blank_topic_and_note_become_empty_strings
    post_booking(topic: '   ', note: "\n  \n")

    assert_equal 201, last_response.status

    text_fields_equal(JSON.parse(last_response.body), topic: '', note: '')
  end

  private

  def create_consult_type
    post_json '/api/meeting-types', { id: 'consult', name: 'Созвон', description: '', duration: 60 }

    assert_equal 201, last_response.status
  end

  def book_with_text
    post_booking(topic: "  #{TOPIC}  ", note: "  Первая строка\nВторая строка  ")

    assert_equal 201, last_response.status
  end

  def text_fields_equal(body, topic:, note:)
    assert_equal topic, body['topic']
    assert_equal note, body['note']
  end

  def post_booking(**overrides)
    input = {
      meeting_type_id: 'consult',
      name: 'Иван',
      email: 'ivan@example.com',
      date: moscow_date(2),
      start: '10:00'
    }.merge(overrides)

    post_json '/api/bookings', input
  end

  def moscow_date(offset)
    ((Time.now.getutc + MOSCOW_UTC_OFFSET) + (offset * 24 * 3600)).strftime('%Y-%m-%d')
  end
end

# Негативный сценарий темы и заметки: приложение обязано само ответить 422/409, поэтому
# запросы идут без RequestValidation, а ответы по-прежнему сверяются с контрактом.
class BookingsTopicNoteRejectionTest < Minitest::Test
  include Rack::Test::Methods

  MOSCOW_UTC_OFFSET = 3 * 3600
  NON_STRING_VALUES = [123, nil, ['тема'], { 'text' => 'тема' }].freeze

  def app = RESPONSE_ONLY_APP

  def setup
    App.settings.store.reset!
    create_consult_type
  end

  def test_topic_longer_than_120_returns_validation_without_creating_booking
    post_booking(topic: 'т' * 121)

    assert_equal 422, last_response.status
    reject_field_code

    assert_equal 0, App.settings.store.bookings.length
  end

  def test_note_longer_than_500_returns_validation_without_creating_booking
    post_booking(note: 'n' * 501)

    assert_equal 422, last_response.status
    reject_field_code

    assert_equal 0, App.settings.store.bookings.length
  end

  def test_non_string_topic_or_note_returns_validation
    NON_STRING_VALUES.each do |value|
      reject_field('topic', value)
      reject_field('note', value)
    end

    assert_equal 0, App.settings.store.bookings.length
  end

  def test_conflict_with_topic_and_note_keeps_store_unchanged
    book_with_text
    post_booking(topic: 'Другая тема', note: 'Другая заметка')

    assert_equal 409, last_response.status
    assert_equal 'conflict', JSON.parse(last_response.body)['code']
    assert_equal 1, App.settings.store.bookings.length
  end

  def test_conflict_keeps_created_booking_text
    book_with_text
    post_booking(topic: 'Другая тема', note: 'Другая заметка')

    get '/api/bookings'

    assert_equal 200, last_response.status
    text_fields_equal(JSON.parse(last_response.body).first, topic: 'Подготовка', note: 'Детали')
  end

  private

  def create_consult_type
    post_json '/api/meeting-types', { id: 'consult', name: 'Созвон', description: '', duration: 60 }

    assert_equal 201, last_response.status
  end

  def book_with_text
    post_booking(topic: '  Подготовка  ', note: '  Детали  ')

    assert_equal 201, last_response.status

    text_fields_equal(JSON.parse(last_response.body), topic: 'Подготовка', note: 'Детали')
  end

  def text_fields_equal(body, topic:, note:)
    assert_equal topic, body['topic']
    assert_equal note, body['note']
  end

  def reject_field(field, value)
    post_booking(**{ field => value })

    assert_equal 422, last_response.status, "#{field} #{value.inspect} должен отклоняться"
    reject_field_code
  end

  def reject_field_code
    assert_equal 'validation', JSON.parse(last_response.body)['code']
  end

  def post_booking(**overrides)
    input = {
      meeting_type_id: 'consult',
      name: 'Иван',
      email: 'ivan@example.com',
      date: moscow_date(2),
      start: '10:00'
    }.merge(overrides)

    post_json '/api/bookings', input
  end

  def moscow_date(offset)
    ((Time.now.getutc + MOSCOW_UTC_OFFSET) + (offset * 24 * 3600)).strftime('%Y-%m-%d')
  end
end
