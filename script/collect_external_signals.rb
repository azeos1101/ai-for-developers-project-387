#!/usr/bin/env ruby
# frozen_string_literal: true

# Собирает внешние сигналы регулярного аудита («Что дальше» п. 3) и печатает JSON
# на stdout: метрики приложения GET $APP_URL/api/metrics, коллектор ошибок
# $ERROR_COLLECTOR_URL и Search Console $SEARCH_CONSOLE_URL (опциональные токены
# ERROR_COLLECTOR_TOKEN и SEARCH_CONSOLE_TOKEN уходят как Bearer). Режим аудита
# AUDIT_MODE=unavailable пропускает опрос стенда. Логики здесь нет: разбор
# в lib/external_signals.rb, он покрыт test/external_signals_test.rb.
# Только stdlib — системный ruby раннера достаточен, `bundle install` не нужен.

require 'json'
require_relative '../lib/external_signals'

puts JSON.pretty_generate(ExternalSignals.collect)
