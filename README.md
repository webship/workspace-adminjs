# @webship.co/workspace-adminjs

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-adminjs) · [GitHub](https://github.com/webship/workspace-adminjs) · [Issues](https://github.com/webship/workspace-adminjs/issues) · [Releases](https://github.com/webship/workspace-adminjs/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

AdminJS for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
AdminJS admin panel app in containers (the test app of the step pack: an Express app with AdminJS 7, Books, Authors
and Categories, the Publish and Unpublish actions of a book, a dashboard of its own and the sign-in of the
authenticated router, served in production mode), a tool that runs npm, a restart and the accounts on an app, the
default accounts in their roles, the [AdminJS step pack](https://github.com/webship/adminjs-steps)
wired into the workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each
listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): an AdminJS app is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its apps with a file of
its own (`.ddev/config.adminjs.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its app the way the
workspace's other JavaScript framework plugins do: a generic project whose web container serves the app as a daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-adminjs --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate adminjs --with-needs                        # plugins.adminjs in settings.yml
bash core/scripts/plugins.sh --install adminjs                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure adminjs                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require adminjs --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove adminjs` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-adminjs-project.sh`, `cmd-tools-adminjs-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `adminjs-site-builder`, `adminjs-tester` | `ai-agents/` |
| The skill `adminjs-scenarios` | `ai-skills/` |
| The command `/adminjs-test` | `ai-commands/` |
| The prompts `adminjs-build-and-test`, `adminjs-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate adminjs --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install adminjs
```

Everything the builder runs for an app runs in containers, through the container tool the workspace already needs:
npm (which also fetches the test app from the step pack's package and installs its packages from its lock file) and
the app's server run in the web container. The plugin asks for no command of its own on the
machine. Its apps run on DDEV, the workspace's default runtime; the builder does not offer the other runtimes of the
workspace yet.

An app is one web container with Node.js 24, capped at 1 GB (the running app needs about 150 MB; the bundle of its
components at the start a little more), and no database container: the test app keeps its data in a JSON file of the
project.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-adminjs-project.sh` | The builder, in the Build list as **AdminJS (an admin panel app, with the test app)**, installed into every sites folder |
| `commands/cmd-tools-adminjs-cli.sh` | The run of an app: what the app is, npm in its folder, a restart, its log, what it holds, the default accounts |
| `scripts/functions/fun-adminjs.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_adminjs_users`, `add_adminjs_users`, `cancel_adminjs_users`, `testing_configure_adminjs`) |
| `scripts/args/arg-adminjs.sh`, `arg-adminjs-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature an app gets when testing is set up |
| `ai/agents/adminjs-site-builder.md` | The agent that builds and maintains apps with these commands |
| `ai/agents/adminjs-tester.md` | The agent that writes and runs scenarios with the AdminJS step pack |
| `ai/skills/adminjs-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real admin, four example features |
| `ai/commands/adminjs-test.md` | The slash command `/adminjs-test <site>`: set up, match every step, run, report |
| `ai/prompts/adminjs-build-and-test.md`, `adminjs-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about AdminJS here |
| `features/adminjs.feature` | Scenarios for the dashboard's own browser suite |

The test app itself (`site/` of `@webship-js/adminjs-steps`) is not copied here: the builder takes it from the step
pack's package at the release line it pins (`^2.0.0`), so the app the workspace builds is the one the pack's CI proves.
`ADMINJS_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A framework ships no fixed screens, and DDEV has no project type for this one. The plugin keeps the shape of the
reference and changes only this:

| | WordPress (the reference) | AdminJS |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.adminjs.yaml`: the app's server as a daemon of the web container, the router's port, and the plugin's claim on the project |
| Getting the code | `wp core download` | `--install` takes the test app from the step pack's package and installs its packages from its lock file (`npm ci`) in the web container; the admin panel's release is the one the lock file pins |
| Install | `wp core install` | None: the app seeds its data from `seed.json` on its first start, and bundles its dashboard component as it starts |
| Database | MariaDB | None: the app's own JSON store (an adapter of the admin panel's kind) keeps its data in `data/db.json` of the project |
| Accounts | WP-CLI | A file only its owner reads, which the accounts tool of the test app reads and deletes; the app keeps a scrypt hash only (never on a command line) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`adminjs`) |

No public domain and no account anywhere: the app answers at `https://<name>.ddev.site` through the container tool's
router. AdminJS is under the MIT licence; its paid and hosted features are not used.

## Users and roles

The accounts the plugin makes in the test app, the ones a scenario logs in as.

| User | Role | What they can do |
| --- | --- | --- |
| `administrator` | administrator | Everything: create, edit, delete, "Delete all", the Publish and Unpublish actions |
| `editor` | editor | Create and edit records; no delete, no "Delete all", no Publish or Unpublish |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-adminjs-project.sh adminjssite --install --add-users     # the test app of the step pack, with its accounts
bash cmd-adminjs-project.sh adminjsbare                           # the container only, for an app of your own
```

| Flag | What it does |
| --- | --- |
| `--install` | The test app of the step pack (AdminJS 7.8.17 and its Express plugin, pinned by its lock file): Books, Authors and Categories with seed data (12 books, 4 authors, 3 categories), the Publish and Unpublish actions of a book, a dashboard, the sign-in; served in production mode. Without it the container only: put an app of your own at the project's root (`server.mjs` on port 3000) |
| `--add-users` | With `--install`: the accounts administrator and editor |
| `--launch` | Open the admin when it is ready |

The admin answers at `https://adminjssite.ddev.site/admin`. A project of the same name is deleted first. A build takes
about two minutes (most of it npm).

`ddev config`, `ddev start` and `ddev restart` run one at a time on the machine: the builder and its tool hold the
lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder; `WORKSPACE_DDEV_LOCK`
names another file), so two builds never recreate DDEV's router at once. The builder waits for the app by asking it
again, not by sleeping. Two optional keys in `core/config/plugin.adminjs.settings.yml` set how long: `wait` (the
seconds it waits for the app to answer, 180 by default) and `lock_wait` (the seconds it waits for the lock, 1800).

### Work on an app

```bash
bash cmd-tools-adminjs-cli.sh adminjssite                         # release, address, what it holds
bash cmd-tools-adminjs-cli.sh adminjssite --npm "ls adminjs"      # npm in the app folder of the web container
bash cmd-tools-adminjs-cli.sh adminjssite --restart               # the app's server started again
bash cmd-tools-adminjs-cli.sh adminjssite --logs                  # the end of the web container's log
bash cmd-tools-adminjs-cli.sh adminjssite --counts                # the accounts and the records the test app holds
bash cmd-tools-adminjs-cli.sh adminjssite --add-users             # the default accounts again
bash cmd-tools-adminjs-cli.sh adminjssite --cancel-users          # remove them
```

A value of `--npm` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of its
own.

### The default accounts

| Account | Email (what the sign-in page asks for) | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | administrator@example.com | administrator: everything | `administrator` |
| `editor` | editor@example.com | editor: creates and edits, no delete, no Publish | `editor` |

Each account has the password of the workspace's other default lists. They are written to a file only its owner reads, which the accounts tool of the test app reads and deletes; the
app keeps a scrypt hash only (never on a command line). **Cancel** removes them; the app reads the accounts at each
sign-in, so a removed account signs in no more. They are for
local apps and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for an app this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh adminjssite adminjs       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh adminjssite adminjs
```

An app built without `--install` has not the test app: the tools say so and change nothing.

### Test an app

```bash
bash cmd-tools-testing.sh adminjssite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh adminjssite --run            # run the suite in the container
bash cmd-tools-testing.sh adminjssite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an AdminJS app it also adds `@webship-js/adminjs-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry (the
handles above with the email the sign-in page asks for, overridable with `WEBSHIP_USER_<HANDLE>_USERNAME` and
`_PASSWORD`), the tags that keep the pack's assertions that must fail out of a normal run, and the app's address in
place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has none, and
makes sure the default accounts are in an app with the test app. Run it again and it adds what is missing and keeps
what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `adminjs-scenarios` lists them
by area):

```gherkin
Feature: The books
  Scenario: The drafts, and what an editor is not offered
    Given I am logged in as "editor"
    When I open the "Books" list
    And I filter the list by "Status" with "Draft"
    Then the list should count 3 records
    When I open the row "Winter Letters"
    Then the page should offer the "Edit" action
    And the page should not offer the "Publish" action
    And the page should not offer the "Delete" action
```

`tests/features/site.feature` and the features of the step pack pass on an app built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `adminjs-site-builder` | Build, maintain or remove an app with the commands above, in containers only |
| Agent | `adminjs-tester` | Set the testing stack up, look at the admin in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `adminjs-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real admin, and four features that pass on an app with the test app and the default accounts |
| Command | `/adminjs-test <site> [feature or @tag]` | Run the suite of an app from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `adminjs-build-and-test` | Start a session that builds an app, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `adminjs-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of an app |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh adminjs-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh adminjs-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh adminjs-test --install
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

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/adminjs.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
