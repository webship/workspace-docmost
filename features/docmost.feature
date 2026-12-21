Feature: The Docmost plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the Docmost builder, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Docmost"
     When I go to "/settings/plugin/docmost"
     Then I should see "@webship.co/workspace-docmost"
      And I should see "cmd-docmost-project.sh"
      And I should see "docmost-site-builder"

  Scenario: A sites folder offers the Docmost builder
    Given I am on "/dev"
     Then "option[value='cmd-docmost-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=docmost-"
     Then I should see "docmost-site-builder"
      And I should see "docmost-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=docmost-scenarios"
     Then I should see "docmost-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=docmost-test"
     Then I should see "docmost-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=docmost-"
     Then I should see "docmost-build-and-test"
      And I should see "docmost-scenarios-for-an-area"
