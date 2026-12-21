---
name: docmost-scenarios
description: Write webship-js scenarios for a Docmost wiki in the Webship Workspace from phrases that exist — the step pack's steps by area (the sign-in page and who is signed in, the setup of a new instance, spaces and their members, the page tree, pages typed as a person types, the breadcrumb, favourites, the page history, the trash, comments, sharing to the web, the members of the workspace, invitations, groups, the search, preferences, the notices and the field errors), the handles of the users registry, the traps found on a real app, and four features that pass on an app built with the test content and the default accounts. Use when writing or fixing a scenario for the app, choosing a step for a page or a space, or turning a manual check of a role into a feature.
---

# docmost-scenarios

Scenarios for an app built with the Docmost plugin (`bash cmd-docmost-project.sh <site> --install
--add-users`: the app, the test content, the default accounts) in a container-based workspace (DDEV by default),
tested with webship-js and `@webship-js/docmost-steps` once `bash cmd-tools-testing.sh <site>` set the project up.
Every phrase below exists in the pack or in webship-js; a scenario names no platform in its phrases.

## The accounts

Log in by a handle of the users registry in `cucumber.js`: `administrator` (the owner of the workspace:
everything) and `member` (a member: reads and writes the spaces "Everyone" may edit; no invitations, no groups, no
new spaces). Each signs in with its email address. Never write a password; never create or delete an account in a
suite.

## The session, notices and forms

```gherkin
Given I am logged in as "member"
Given I log in as "administrator"
When I try to log in with the email "member@example.com" and the password "not-the-password"
Then the login should be refused with "Email or password does not match"
Then I should be logged in as "member"
Then I should not be logged in
When I log out
Then I should see the notice "Page moved to trash"
Then the field "Space slug" should show the error "must start with a letter or number"
```

## Spaces

```gherkin
Then the list of spaces should show "Handbook"
When I open the space "Handbook"
When I create the space "webship-test space" with the slug "webship-test-space" and the description "Made by a test"
When I try to create the space "x" with the slug "-x"
When I add "Everyone" to the members of the space as "Can view"
Then the members of the space should list "Everyone" as "Can view"
When I remove "Everyone" from the members of the space
When I move the space to the trash
When I delete the space "webship-test space" from the trash for good
Then the trash of spaces should not hold "webship-test space"
```

## Pages

```gherkin
When I open the page "Getting started"
When I expand the page "Getting started" in the page tree
Then the page tree should show "Install"
When I create the page "webship-test page"
When I create the page "webship-test child" under "webship-test page"
When I change the page title to "webship-test renamed"
When I add the paragraph "Hello from a test." to the page content
When I add the heading "webship-test section" to the page content
When I add the list "first, second" to the page content
Then the page content should show "Hello from a test."
Then the page content should show the heading "First steps"
Then the app should have stored "Hello from a test." in the page
Then the breadcrumb should read "Getting started / Install"
When I choose "Add to favorites" from the page actions
Then the favorites should list "Release notes"
Then the page history should list a version by "administrator" within 150 seconds
When I move the page to the space "General"
When I move the page to the trash
Then the trash should hold "webship-test page"
When I restore the page "webship-test page" from the trash
When I delete the page "webship-test page" from the trash for good
```

## Comments and sharing

```gherkin
When I add the comment "webship-test comment"
When I reply "webship-test reply" to the comment "webship-test comment"
When I resolve the comment "webship-test comment"
Then the resolved comments should show "webship-test comment"
When I reopen the comment "webship-test comment"
When I delete the comment "webship-test comment"
When I share the page to the web
Then the page should be shared to the web
When I open the public link of the page
Then I should see the shared page "webship-test shared"
When I stop sharing the page to the web
```

## People, search and preferences

```gherkin
Then the members of the workspace should list "member@example.com" as "Member"
When I invite "webship-test@example.com" to the workspace as "Member"
Then the pending invitations should list "webship-test@example.com" as "Member"
When I revoke the invitation of "webship-test@example.com"
When I create the group "webship-test group" with the description "Made by a test"
When I add "member" to the group "webship-test group"
Then the group "webship-test group" should list "member@example.com"
When I delete the group "webship-test group"
When I search the pages for "Getting started"
Then the search should find the page "Getting started"
Then the search should find nothing
When I turn on the preference "Full page width"
Then the preference "Full page width" should be on
When I choose the "Dark" theme
Then the page should be drawn in the dark scheme
```

## The setup (a new instance only)

```gherkin
When I set up the workspace "Webship Wiki" as "administrator"
```

Tag such a feature `@first-run`: it runs once, on an app built with neither `--install` nor `--add-users`, and the
default tags leave it out.

## Traps found on a real app

- The editor shows a page read-only until its live copy is in step with the server; the content steps wait for it.
- The server stores what is typed about ten seconds later: before a visitor opens a public link, wait with
  `Then the app should have stored "…" in the page`.
- A page's first history version is saved about a minute after an edit: give the history step a length.
- Name what a scenario makes `webship-test …`, and put it away in the same scenario: a page to the trash and then
  `I delete the page "…" from the trash for good`; a space likewise.
- The app allows ten sign-ins a minute; the pack takes up the session it opened for an account.
- Page permissions, verified pages, two-factor sign-in and API keys are paid features: leave them out.

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Docmost.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on the clock),
  `ch10-authentication-authorization.md` (logins, refusals and what each role may do) and
  `ch06-form-testing-recipes.md` (the fields, messages and buttons of a form).

## Examples

Four features that pass on an app built with `--install --add-users`, in `examples/`:
`examples/session.feature`, `examples/spaces.feature`, `examples/pages.feature`,
`examples/comments.feature`.
