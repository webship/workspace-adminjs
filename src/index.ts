/**
 * AdminJS for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/adminjs/ (with the first feature of an app), and its
 * AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the
 * command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the
 * Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other.
 * What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. An AdminJS app is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.adminjs.yaml, and the core's tools call its functions under adminjs.
 */
export const PLATFORM = 'adminjs';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-adminjs-project.sh', 'cmd-tools-adminjs-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['adminjs-site-builder', 'adminjs-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['adminjs-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['adminjs-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['adminjs-build-and-test', 'adminjs-scenarios-for-an-area'];

/** What the assistant is told about AdminJS in this workspace. */
export function assistantContext(): string {
  return [
    'AdminJS (a plugin, @webship.co/workspace-adminjs): an admin panel app is built with',
    '`bash cmd-adminjs-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'a DDEV project of type generic with no database container (the web container capped at 1 GB, Node.js 24), whose daemon serves the app on port 3000 in production mode at https://<name>.ddev.site/admin.',
    '`--install` puts the test app of the step pack @webship-js/adminjs-steps at the project\'s root (an Express app with AdminJS 7: Books, Authors and Categories in a JSON store with its data in data/db.json,',
    'the Publish and Unpublish actions of a book, a dashboard of its own, and the sign-in of the authenticated router; an editor may not delete a record or publish a book), its packages installed from its lock file;',
    '`--add-users` makes the accounts administrator and editor, each @example.com (the email is what the sign-in page asks for) with the workspace\'s shared password.',
    '`bash cmd-tools-adminjs-cli.sh <name>` says what the app is; `--npm <args>` runs npm in the app folder of the web container,',
    '`--restart` starts its server again, `--logs` shows its log,',
    '`--counts` says what the test app holds, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the AdminJS step pack; `--run` runs the suite.',
    `For AdminJS work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source admin panel and its own packages: never a paid feature, a hosted service or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
