# frozen_string_literal: true

require_relative 'test_helper'
require 'yaml'

# Кастомные агенты OpenCode (.opencode/agents/) и их привязка к воркфлоу
# (.github/workflows/): read-only агенты reader/review не имеют прав на запись,
# coder получает права на правку с запретом разрушительных команд, а воркфлоу
# /explain, /fix и авторевью вызывают своих агентов.
class AgentsConfigTest < Minitest::Test
  AGENTS_PATH = File.expand_path('../.opencode/agents', __dir__)
  WORKFLOWS_PATH = File.expand_path('../.github/workflows', __dir__)

  # Единственные shell-команды read-only агента: git/gh для чтения репозитория,
  # issue и PR. Всё остальное запрещает "*": deny (last-match-wins).
  READER_BASH_ALLOW = [
    'git status*', 'git diff*', 'git log*', 'git show*',
    'gh issue view*', 'gh issue list*',
    'gh pr view*', 'gh pr list*', 'gh pr diff*', 'gh pr checks*'
  ].freeze

  # Разрушительные и необратимые операции, которые coder обязан запрещать явно
  # поверх общего "*": allow (last-match-wins).
  CODER_BASH_DENY = [
    'git push --force*', 'git push -f*', 'git reset --hard*',
    'git clean -fd*', 'gh pr merge*', 'gh repo delete*'
  ].freeze

  def test_reader_runs_in_all_mode_without_file_edits
    permission = agent_frontmatter('reader').fetch('permission')

    assert_equal 'all', agent_frontmatter('reader')['mode']
    assert_equal 'deny', permission.fetch('edit')
    assert_equal 'deny', permission.fetch('write')
  end

  def test_reader_bash_denies_everything_except_read_only_git_and_gh
    bash = agent_frontmatter('reader').fetch('permission').fetch('bash')
    expected = READER_BASH_ALLOW.to_h { |command| [command, 'allow'] }

    assert_equal 'deny', bash.fetch('*')
    assert_equal expected, bash.slice(*READER_BASH_ALLOW)
  end

  def test_review_runs_in_all_mode_without_file_edits
    permission = agent_frontmatter('review').fetch('permission')

    assert_equal 'all', agent_frontmatter('review')['mode']
    assert_equal 'deny', permission.fetch('edit')
    assert_equal 'deny', permission.fetch('write')
  end

  def test_review_bash_denies_everything_by_default
    bash = agent_frontmatter('review').fetch('permission').fetch('bash')

    assert_equal 'deny', bash.fetch('*')
  end

  def test_coder_runs_in_all_mode_with_edit_and_write_rights
    permission = agent_frontmatter('coder').fetch('permission')

    assert_equal 'all', agent_frontmatter('coder')['mode']
    assert_equal 'allow', permission.fetch('edit')
    assert_equal 'allow', permission.fetch('write')
  end

  def test_coder_bash_allows_work_but_denies_destructive_operations
    bash = agent_frontmatter('coder').fetch('permission').fetch('bash')
    expected = CODER_BASH_DENY.to_h { |command| [command, 'deny'] }

    assert_equal 'allow', bash.fetch('*')
    assert_equal expected, bash.slice(*CODER_BASH_DENY)
  end

  def test_explain_workflow_runs_reader_agent
    assert_equal 'reader', workflow_step_agent('opencode-explain.yml', 'Run OpenCode')
  end

  def test_fix_workflow_runs_coder_agent
    assert_equal 'coder', workflow_step_agent('opencode-fix.yml', 'Run OpenCode')
  end

  def test_review_workflow_runs_review_agent
    assert_includes workflow_text('opencode-review.yml'), '--agent review'
  end

  private

  # YAML-frontmatter настройки агента из .opencode/agents/<name>.md.
  def agent_frontmatter(name)
    text = File.read(File.join(AGENTS_PATH, "#{name}.md"))

    YAML.safe_load(text[/\A---\n(.*?)\n---\n/m, 1])
  end

  # Поле `agent` шага с именем step_name из воркфлоу .github/workflows/<name>.
  def workflow_step_agent(name, step_name)
    doc = YAML.safe_load_file(File.join(WORKFLOWS_PATH, name))
    steps = doc.fetch('jobs').values.flat_map { |job| job.fetch('steps', []) }
    step = steps.find { |candidate| candidate['name'] == step_name }

    step.fetch('with').fetch('agent')
  end

  def workflow_text(name)
    File.read(File.join(WORKFLOWS_PATH, name))
  end
end
