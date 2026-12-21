/**
 * Docmost for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/docmost/ (with the first feature of an app),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Docmost app is a DDEV project of type php (nginx in front of the app, with the app, its database
 * and its queue as services): the plugin claims it with .ddev/config.docmost.yaml, and the core's tools call its
 * functions under docmost.
 */
export const PLATFORM = 'docmost';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-docmost-project.sh', 'cmd-tools-docmost-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['docmost-site-builder', 'docmost-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['docmost-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['docmost-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['docmost-build-and-test', 'docmost-scenarios-for-an-area'];

/** What the assistant is told about Docmost in this workspace. */
export function assistantContext(): string {
  return [
    'Docmost (a plugin, @webship.co/workspace-docmost): the open-source wiki is built with',
    '`bash cmd-docmost-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'a DDEV project of type php with no database container of DDEV\'s, whose nginx sends https://<name>.ddev.site to the app (the official docmost/docmost image, the community edition with no licence key and telemetry off, with its PostgreSQL and Redis), each container capped at 1 GB.',
    'Without --add-users and --install the app shows its setup form.',
    '`--add-users` makes the workspace and the accounts administrator (its owner) and member, signing in as administrator@example.com and member@example.com with the workspace\'s shared password;',
    '`--install` adds the test content of the step pack @webship-js/docmost-steps (the space Handbook with the pages Getting started, Install under it, and Release notes; the group Everyone as its writers).',
    '`bash cmd-tools-docmost-cli.sh <name>` says what the app is; `--sql <query>` queries its database,',
    '`--restart` restarts the project, `--logs` shows the app\'s log,',
    '`--counts` says what the app holds, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Docmost step pack; `--run` runs the suite.',
    `For Docmost work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the community edition: never a licence key, a paid feature or a sign-in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
