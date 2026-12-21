# @webship.co/workspace-docmost

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-docmost) · [GitHub](https://github.com/webship/workspace-docmost) · [Issues](https://github.com/webship/workspace-docmost/issues) · [Releases](https://github.com/webship/workspace-docmost/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

<p align="center"><img src="https://raw.githubusercontent.com/webship/docmost-steps/2.0.x/assets/logo.png" alt="Docmost logo" width="120"></p>

Docmost for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
Docmost wiki in containers (its official image, the community edition with no licence key and telemetry off, with its
PostgreSQL and Redis), the workspace and the default accounts in their roles, the test content of the step pack, a
tool that queries its database, restarts it, shows its log and says what it holds, the
[Docmost step pack](https://github.com/webship/docmost-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): an app is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its apps with a file of its own
(`.ddev/config.docmost.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-docmost --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate docmost --with-needs                        # plugins.docmost in settings.yml
bash core/scripts/plugins.sh --install docmost                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure docmost                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require docmost --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove docmost` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-docmost-project.sh`, `cmd-tools-docmost-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `docmost-site-builder`, `docmost-tester` | `ai-agents/` |
| The skill `docmost-scenarios` | `ai-skills/` |
| The command `/docmost-test` | `ai-commands/` |
| The prompts `docmost-build-and-test`, `docmost-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate docmost --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install docmost
```

Everything the builder runs for an app runs in containers, through the container tool the workspace already needs:
the app, its database and its queue are services of the project, and every script the builder runs in the app is read
from its input in the app's container (or the database container). The plugin asks for no command of its own on the
machine. Its apps run on DDEV, the workspace's default runtime; the builder does not offer the other runtimes of the
workspace yet.

An app is four containers, each capped at 1 GB: the web container (nginx in front of the app, WebSockets included),
`docmost` (the app, about 250 MB), `postgres` (about 50 MB) and `redis` (about 10 MB). Nothing is published on the
machine.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-docmost-project.sh` | The builder, in the Build list as **Docmost (an open-source wiki)**, installed into every sites folder |
| `commands/cmd-tools-docmost-cli.sh` | The run of an app: what it is, a query on its database, a restart, its log, what it holds, the default accounts |
| `scripts/functions/fun-docmost.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_docmost_users`, `add_docmost_users`, `cancel_docmost_users`, `testing_configure_docmost`) |
| `scripts/args/arg-docmost.sh`, `arg-docmost-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature an app gets when testing is set up |
| `ai/agents/docmost-site-builder.md` | The agent that builds and maintains apps with these commands |
| `ai/agents/docmost-tester.md` | The agent that writes and runs scenarios with the step pack |
| `ai/skills/docmost-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real app, four example features |
| `ai/commands/docmost-test.md` | The slash command `/docmost-test <site>`: set up, match every step, run, report |
| `ai/prompts/docmost-build-and-test.md`, `docmost-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Docmost here |
| `features/docmost.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

| | WordPress (the reference) | Docmost |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --webserver-type=nginx-fpm`, no database container of DDEV's; nginx sends every request to the app |
| Recognised by | The DDEV project type | The file `.ddev/config.docmost.yaml`, the plugin's claim on the project (it tells the web container where the app answers) |
| Getting the code | `wp core download` | The official image `docmost/docmost` (0.98.2), `postgres:18-alpine`, `redis:8-alpine` (`DOCMOST_VERSION`, `DOCMOST_DB_IMAGE`, `DOCMOST_REDIS_IMAGE` change them) |
| Install | `wp core install` | The app migrates itself at its first start and shows its setup form; `--add-users` fills it through the app's own API (the workspace `Webship Wiki` and its owner). Its secret and database password are made once into `.ddev/.env.docmost` (only its owner reads it) |
| Database | MariaDB | PostgreSQL and Redis, services of the project |
| Accounts | WP-CLI | The app's own API (an invitation, accepted with the link it gives; no mail leaves the project), and a bcrypt hash made by the app's own bcrypt for an account that is there already, read from the scripts' input (never on a command line) |
| Removing it | `ddev delete` | The same; the app's volumes go with it |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`docmost`) |

No public domain and no account anywhere: the app answers at `https://<name>.ddev.site` through the container tool's
router. Docmost's core is under the AGPL-3.0, its `ee` folders under its own enterprise licence: only the community
features are used, with no licence key; the paid features (page permissions, verified pages, AI, two-factor sign-in,
SSO, API keys, the audit log) show turned off.

## Users and roles

| User | Email (what the sign-in page asks for) | Role | What they can do |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Owner of the workspace | Everything |
| `member` | `member@example.com` | Member | Read and write the spaces "Everyone" may edit; no invitations, no groups, no new spaces |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-docmost-project.sh docmostsite --install --add-users   # the workspace, the accounts, the test content
bash cmd-docmost-project.sh docmostbare                         # the app only: it shows its setup form
```

| Flag | What it does |
| --- | --- |
| `--add-users` | The workspace `Webship Wiki`, its owner administrator and the member member |
| `--install` | The test content of the step pack: the space `Handbook` (slug `handbook`) with the pages `Getting started` (with `Install` under it) and `Release notes`, the group `Everyone` as its writers (and the workspace, owned by administrator, when there is none) |
| `--launch` | Open the app when it is ready |

The app answers at `https://docmostsite.ddev.site`. A project of the same name is deleted first. The first build
pulls the three images (about 600 MB); a build after that takes about a minute.

### Work on an app

```bash
bash cmd-tools-docmost-cli.sh docmostsite                       # release, test content, what it holds
bash cmd-tools-docmost-cli.sh docmostsite --sql "select email, role from users"   # a query on its database
bash cmd-tools-docmost-cli.sh docmostsite --restart             # the project's containers restarted
bash cmd-tools-docmost-cli.sh docmostsite --logs                # the end of the app's log
bash cmd-tools-docmost-cli.sh docmostsite --counts              # accounts, groups, spaces, pages, comments, shares, favourites, invitations
bash cmd-tools-docmost-cli.sh docmostsite --add-users           # the default accounts again
bash cmd-tools-docmost-cli.sh docmostsite --cancel-users        # remove them (the owner stays)
```

The query goes to the database container on its input, never on a command line.

### The default accounts

| Account | Email (what the sign-in page asks for) | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | administrator@example.com | Owner of the workspace | `administrator` |
| `member` | member@example.com | Member | `member` |

Each account has the password of the workspace's other default lists. **Cancel** removes the member; the owner stays,
as the workspace needs one. They are for local apps and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for an app this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh docmostsite docmost       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh docmostsite docmost
```

### Test an app

```bash
bash cmd-tools-testing.sh docmostsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh docmostsite --run            # run the suite in the container
bash cmd-tools-testing.sh docmostsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Docmost app it also adds `@webship-js/docmost-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry (the
handles above with the email the sign-in page asks for, overridable with `WEBSHIP_USER_<HANDLE>_USERNAME` and
`_PASSWORD`), the pack's settings (`wiki`), the tags that keep the pack's assertions that must fail and its setup
feature out of a normal run, the browser noise of the app to leave out, and the app's address in place of the
starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has none. Run it again
and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `docmost-scenarios` lists them by
area):

```gherkin
Feature: A page of the handbook
  Scenario: A page is written, read back and put away
    Given I am logged in as "administrator"
    And I open the space "Handbook"
    When I create the page "webship-test notes"
    And I add the paragraph "Written by a scenario." to the page content
    Then the page content should show "Written by a scenario."
    When I move the page to the trash
    And I delete the page "webship-test notes" from the trash for good
    Then the page tree should not show "webship-test notes"
```

`tests/features/site.feature` and the features of the step pack pass on an app built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `docmost-site-builder` | Build, maintain or remove an app with the commands above, in containers only |
| Agent | `docmost-tester` | Set the testing stack up, look at the app in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `docmost-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real app, and four features that pass on an app with the test content and the default accounts |
| Command | `/docmost-test <site> [feature or @tag]` | Run the suite of an app from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `docmost-build-and-test` | Start a session that builds an app, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `docmost-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of an app |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh docmost-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh docmost-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh docmost-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/docmost.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
