# A first feature for a Docmost app of the Webship Workspace, placed in tests/features/ by the testing setup
# (cmd-tools-testing.sh <site>) of an app built with --install --add-users. Every step is one of webship-js or of
# @webship-js/docmost-steps; the accounts come from the users registry of cucumber.js, and nothing a scenario
# makes is left behind.
@site
Feature: The wiki of this site
  As a person who writes the team's pages
  I want to sign in, read the handbook and write a page
  So that I know the app works before I change it

  Scenario: The administrator signs in and out
    Given I am logged in as "administrator"
    Then I should be logged in as "administrator"
    When I log out
    Then I should not be logged in

  Scenario: A wrong password is refused
    When I try to log in with the email "member@example.com" and the password "not-the-password"
    Then the login should be refused with "Email or password does not match"

  Scenario: A member reads the handbook
    Given I am logged in as "member"
    And I open the space "Handbook"
    Then the page tree should show "Getting started"
    When I open the page "Getting started"
    Then the page content should show "Welcome to the handbook."

  Scenario: A page is written, then put away for good
    Given I am logged in as "administrator"
    And I open the space "Handbook"
    When I create the page "webship-test site page"
    And I add the paragraph "Written by the first feature." to the page content
    Then the page content should show "Written by the first feature."
    When I move the page to the trash
    And I delete the page "webship-test site page" from the trash for good
    Then the page tree should not show "webship-test site page"
