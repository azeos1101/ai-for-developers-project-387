#!/usr/bin/env ruby
# frozen_string_literal: true

# Тонкая обёртка над AuditClassifier для workflow `opencode-audit`: аргументы —
# три пути к JSON-файлам (summary.json, issues.json, merged-prs.json), на stdout
# — JSON результата AuditClassifier.classify. Логики здесь нет: все решения
# в lib/audit_classifier.rb, они покрыты test/audit_classifier_test.rb.
require 'json'
require_relative '../lib/audit_classifier'

USAGE = 'usage: ruby script/classify_audit.rb <summary.json> <issues.json> <merged-prs.json>'

abort USAGE if ARGV.length != 3

def read_json(path)
  JSON.parse(File.read(path))
end

result = AuditClassifier.classify(
  summary: read_json(ARGV[0]),
  issues: read_json(ARGV[1]),
  merged_prs: read_json(ARGV[2])
)
puts JSON.pretty_generate(result)
