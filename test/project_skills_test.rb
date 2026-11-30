# frozen_string_literal: true

require_relative 'test_helper'
require 'yaml'

# Проектные скиллы репозитория («Что дальше» п. 5): у каждого из трёх
# (.agents/skills/<name>/SKILL.md) валиден YAML-frontmatter с name и description,
# режим вызова соответствует назначению (user-invoked только pr-review-cycle),
# .claude/skills/<name> — относительный симлинк на ../../.agents/skills/<name>,
# ведущий к существующему SKILL.md. Регулярный аудит переиспользует audit-triage:
# prompt шага `Run OpenCode Audit` в .github/workflows/opencode-audit.yml ссылается
# на .agents/skills/audit-triage/SKILL.md (safe_load_file попутно проверяет YAML).
class ProjectSkillsTest < Minitest::Test
  SKILLS_PATH = File.expand_path('../.agents/skills', __dir__)
  CLAUDE_SKILLS_PATH = File.expand_path('../.claude/skills', __dir__)
  WORKFLOWS_PATH = File.expand_path('../.github/workflows', __dir__)

  PROJECT_SKILLS = %w[contract-change pr-review-cycle audit-triage].freeze
  # Модельные скиллы подхватываются агентом по description: ключа
  # disable-model-invocation у них нет (или он false).
  MODEL_INVOKED_SKILLS = %w[contract-change audit-triage].freeze

  def test_each_project_skill_frontmatter_names_itself_with_description
    PROJECT_SKILLS.each do |name|
      frontmatter = skill_frontmatter(name)

      assert_equal name, frontmatter.fetch('name')
      refute_empty frontmatter.fetch('description')
    end
  end

  def test_each_project_skill_has_claude_symlink_to_skill_source
    PROJECT_SKILLS.each do |name|
      link = File.join(CLAUDE_SKILLS_PATH, name)

      assert_equal format('../../.agents/skills/%<name>s', name: name), File.readlink(link)
      assert_path_exists File.join(link, 'SKILL.md')
    end
  end

  def test_contract_change_and_audit_triage_are_model_invoked
    MODEL_INVOKED_SKILLS.each do |name|
      refute skill_frontmatter(name).fetch('disable-model-invocation', false)
    end
  end

  def test_pr_review_cycle_is_user_invoked
    frontmatter = skill_frontmatter('pr-review-cycle')

    assert frontmatter.fetch('disable-model-invocation')
  end

  def test_audit_workflow_reuses_triage_skill
    prompt = audit_run_prompt

    assert_includes prompt, '.agents/skills/audit-triage/SKILL.md'
  end

  private

  # YAML-frontmatter скилла из .agents/skills/<name>/SKILL.md.
  def skill_frontmatter(name)
    text = File.read(File.join(SKILLS_PATH, name, 'SKILL.md'))

    YAML.safe_load(text[/\A---\n(.*?)\n---\n/m, 1])
  end

  # prompt шага `Run OpenCode Audit` воркфлоу opencode-audit.yml.
  def audit_run_prompt
    doc = YAML.safe_load_file(File.join(WORKFLOWS_PATH, 'opencode-audit.yml'))
    steps = doc.fetch('jobs').fetch('audit').fetch('steps')
    step = steps.find { |candidate| candidate['name'] == 'Run OpenCode Audit' }

    step.fetch('with').fetch('prompt')
  end
end
