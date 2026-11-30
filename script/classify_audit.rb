#!/usr/bin/env ruby
# frozen_string_literal: true

# Тонкая обёртка над AuditClassifier для workflow `opencode-audit`: аргументы —
# три или четыре пути к JSON-файлам (summary.json, issues.json, merged-prs.json
# и необязательный external-signals.json из script/collect_external_signals.rb),
# на stdout — JSON результата AuditClassifier.classify. Четвёртый аргумент
# обратимо совместим: без него классификатор работает как раньше (три аргумента).
# Логики здесь нет: все решения в lib/audit_classifier.rb, они покрыты
# test/audit_classifier_test.rb.
require 'json'
require_relative '../lib/audit_classifier'

USAGE = 'usage: ruby script/classify_audit.rb <summary.json> <issues.json> <merged-prs.json> ' \
        '[external-signals.json]'

abort USAGE if ARGV.length < 3 || ARGV.length > 4

def read_json(path)
  JSON.parse(File.read(path))
end

result = AuditClassifier.classify(
  summary: read_json(ARGV[0]),
  issues: read_json(ARGV[1]),
  merged_prs: read_json(ARGV[2]),
  external_signals: ARGV[3] ? read_json(ARGV[3]) : nil
)
puts JSON.pretty_generate(result)
