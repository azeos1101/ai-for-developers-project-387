# frozen_string_literal: true

require_relative 'test_helper'
require 'json'
require 'yaml'

# Загрузка workflow-файлов (.github/workflows) как YAML-документов — общая для
# обоих тестов этого файла; safe_load_file попутно проверяет валидность YAML.
module WorkflowsFixtures
  WORKFLOWS_PATH = File.expand_path('../.github/workflows', __dir__)

  # Все шаги всех джоб воркфлоу <name> — в порядке файла.
  def workflow_steps(name)
    jobs = workflow_doc(name).fetch('jobs')

    jobs.values.flat_map { |job| job.fetch('steps', []) }
  end

  # Шаг воркфлоу по имени; отсутствие шага — явная ошибка теста.
  def workflow_step(name, step_name)
    step = workflow_steps(name).find { |candidate| candidate['name'] == step_name }

    step || raise("В #{name} нет шага #{step_name}")
  end

  # Скрипт единственного шага `Publish failure report` джобы report.
  def report_run(name)
    workflow_doc(name).fetch('jobs').fetch('report').fetch('steps').first.fetch('run')
  end

  private

  def workflow_doc(name)
    YAML.safe_load_file(File.join(WORKFLOWS_PATH, name))
  end
end

# Публикация сессий OpenCode выключена (нет публичных ссылок opncd.ai/s/…):
# "share": "disabled" в opencode.json действует на запуски CLI (включая
# opencode-review.yml с `opencode run`), share: false — на каждый шаг Action
# anomalyco/opencode/github@latest; в opencode.json также external_directory:
# deny. Гейт шагов opencode-explain.yml на проверке происхождения PR.
class WorkflowsShareTest < Minitest::Test
  include WorkflowsFixtures

  # Воркфлоу, вызывающие модель действием anomalyco/opencode/github: каждый
  # такой шаг обязан явно отключить публикацию сессии (share: false).
  ACTION_WORKFLOWS = %w[
    opencode.yml opencode-explain.yml opencode-fix.yml
    opencode-triage.yml opencode-audit.yml
  ].freeze

  def test_opencode_config_disables_published_sessions_and_outside_access
    config = JSON.parse(File.read(File.expand_path('../opencode.json', __dir__)))

    assert_equal 'disabled', config.fetch('share')
    assert_equal 'deny', config.fetch('permission').fetch('external_directory')
  end

  def test_every_opencode_action_step_disables_session_sharing
    ACTION_WORKFLOWS.each do |name|
      steps = workflow_steps(name).select do |step|
        step['uses'].to_s.start_with?('anomalyco/opencode/github')
      end

      assert_operator steps.length, :>, 0, "#{name}: нет шага anomalyco/opencode/github"
      steps.each do |step|
        refute step.fetch('with').fetch('share'), "#{name}: шаг #{step['name']} без share: false"
      end
    end
  end

  def test_explain_gates_checkout_auth_and_agent_on_origin_check
    steps = workflow_steps('opencode-explain.yml')
    gated = steps.select do |step|
      step['uses'].to_s.start_with?('actions/checkout') ||
        step['name'].to_s == 'Sign in to OpenCode' ||
        step['name'].to_s == 'Run OpenCode'
    end

    assert_equal 3, gated.length
    gated.each do |step|
      assert_equal "steps.origin.outputs.allowed == 'true'", step.fetch('if')
    end
  end
end

# Происхождение ветки PR проверяется до авторизации OpenCode в обоих каналах
# (issue_comment и pull_request_review_comment) во всех трёх интерактивных
# воркфлоу: шаг читает head-ветку PR через API до Sign in to OpenCode, чужой
# fork блокируется (failure_reason=fork_pr) без запроса OIDC-ключа модели и
# без отчёта report. Чтение истории Actions в budget fail-closed: без
# «нулевого» фоллбэка, падение шага прокидывается в report как infra; отчёт
# limit_exhausted сохраняет бюджет PR, Head SHA и ссылку на прогон.
class WorkflowsBudgetSafetyTest < Minitest::Test
  include WorkflowsFixtures

  # Интерактивные воркфлоу: шаг, читающий head-ветку PR через API и обязанный
  # идти до "Sign in to OpenCode".
  PR_ORIGIN_STEPS = {
    'opencode.yml' => 'Check PR run budget (before model call)',
    'opencode-fix.yml' => 'Check PR run budget (before model call)',
    'opencode-explain.yml' => 'Check PR origin (before OpenCode auth)'
  }.freeze

  # Пишущие воркфлоу с бюджетом PR: джоба с шагом budget (джоба отчёта всегда
  # называется report).
  BUDGET_JOBS = { 'opencode.yml' => 'opencode', 'opencode-fix.yml' => 'fix' }.freeze

  def test_pr_origin_check_runs_before_opencode_sign_in
    PR_ORIGIN_STEPS.each do |name, step_name|
      names = workflow_steps(name).map { |step| step['name'].to_s }

      assert_includes names, step_name
      assert_operator names.index(step_name), :<, names.index('Sign in to OpenCode'),
                      "#{name}: шаг #{step_name} обязан идти до Sign in to OpenCode"
    end
  end

  def test_pr_origin_check_reads_pr_head_origin_via_api
    PR_ORIGIN_STEPS.each do |name, step_name|
      run = workflow_step(name, step_name).fetch('run')

      assert_includes run, 'pulls/$TARGET_NUMBER'
      assert_includes run, 'head.repo.full_name'
    end
  end

  def test_fork_pr_is_blocked_before_model_call
    BUDGET_JOBS.each_key do |name|
      run = workflow_step(name, PR_ORIGIN_STEPS.fetch(name)).fetch('run')

      assert_includes run, 'failure_reason=fork_pr'
      assert_includes run, 'used_attempts=0'
      assert_includes run, 'echo "head_sha=$head_sha" >> "$GITHUB_OUTPUT"'
    end
  end

  def test_budget_reads_actions_history_fail_closed
    BUDGET_JOBS.each_key do |name|
      run = workflow_step(name, PR_ORIGIN_STEPS.fetch(name)).fetch('run')

      refute_includes run, '|| runs=""'
      refute_includes run, 'if [ -z "$runs" ]'
      assert_includes run, 'gh api --paginate'
    end
  end

  def test_budget_outcome_is_published_to_report_env
    BUDGET_JOBS.each do |name, job|
      doc = workflow_doc(name)

      assert_includes doc.fetch('jobs').fetch(job).fetch('outputs').fetch('budget_outcome'),
                      'steps.budget.outcome'
      assert_includes doc.fetch('jobs').fetch('report').fetch('env').fetch('BUDGET_OUTCOME'),
                      'outputs.budget_outcome'
    end
  end

  def test_budget_failure_is_classified_as_infra_in_report
    BUDGET_JOBS.each_key do |name|
      run = report_run(name)

      assert_includes run, '"$BUDGET_OUTCOME" = "failure"'
      assert_includes run, 'reason=infra'
    end
  end

  def test_report_keeps_limit_exhausted_report_with_budget_and_exit
    BUDGET_JOBS.each_key do |name|
      run = report_run(name)

      assert_includes run, 'limit_exhausted'
      assert_includes run, 'Бюджет PR'
      assert_includes run, 'exit 1'
    end
  end

  def test_report_keeps_head_sha_and_run_link
    BUDGET_JOBS.each_key do |name|
      run = report_run(name)

      assert_includes run, 'Head SHA'
      assert_includes run, 'Логи прогона'
    end
  end

  def test_report_skips_publish_for_fork_pr_events
    BUDGET_JOBS.each do |name, job|
      report_if = workflow_doc(name).fetch('jobs').fetch('report').fetch('if')

      assert_includes report_if, "needs.#{job}.outputs.failure_reason != 'fork_pr'"
    end
  end
end
