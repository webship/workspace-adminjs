import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-adminjs.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app
 * of this plugin has the builder's .ddev/config.adminjs.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'adminjs' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'adminjs-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'adminjs') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.adminjs.yaml'), 'web_extra_daemons:\n  - name: admin\n');
    if (installed) {
      fs.mkdirSync(path.join(dir, 'bin'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'server.mjs'), '');
      fs.writeFileSync(path.join(dir, 'bin', 'accounts.mjs'), '');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'adminjs');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. The accounts
 * tool of the test app (bin/accounts.mjs add) is played too: it records the mode and the content of the accounts
 * file, then deletes it, as the tool does.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *"accounts.mjs add"*) if [ -f .ddev/adminjs-accounts.json ] ; then stat -c %a .ddev/adminjs-accounts.json >> "${DDEV_STDIN:-/dev/null}" ; cat .ddev/adminjs-accounts.json >> "${DDEV_STDIN:-/dev/null}" ; rm -f .ddev/adminjs-accounts.json ; fi ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator and an editor, each with the role of its name, at example addresses', () => {
  const r = bash('set_adminjs_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; f="user_${u}_fullname" ; echo "${!n}|${!m}|${!p}|${!g}|${!f}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['administrator', 'editor']);
  assert.deepStrictEqual(rows.map((x) => x[4]), ['Administrator', 'Editor'], 'the full name the app keeps'); 
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts go to the accounts tool of the test app in a file only its owner reads, never on a command line', () => {
  const p = project('adminjs');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_adminjs_users ; add_adminjs_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec cd \/var\/www\/html && node bin\/accounts\.mjs add \.ddev\/adminjs-accounts\.json/, 'the accounts tool reads the file in the container');
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.doesNotMatch(r.stdout, /dD\.123123ddd/, 'no password in the output');
  const [mode, json] = fs.readFileSync(stdin, 'utf8').split('\n').filter(Boolean);
  assert.strictEqual(mode, '600', 'the file is the owner\'s only');
  const plan = JSON.parse(json);
  assert.strictEqual(plan.password, 'dD.123123ddd');
  assert.deepStrictEqual(plan.accounts.map((a: any) => `${a.email}|${a.role}|${a.fullName}`), ['administrator@example.com|administrator|Administrator', 'editor@example.com|editor|Editor'], 'the app signs in by email');
  assert.ok(!fs.existsSync(path.join(p.dir, '.ddev', 'adminjs-accounts.json')), 'the file is gone after');
});

test('cancelling the default accounts asks the accounts tool to remove them, with no password', () => {
  const p = project('adminjs');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_adminjs_users ; cancel_adminjs_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /node bin\/accounts\.mjs remove administrator@example\.com editor@example\.com/);
  assert.doesNotMatch(recorded, /dD\.123123ddd/);
});

test('the core\'s cancel tool finds the plugin by the name of its list, dash included', () => {
  const p = project('adminjs');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_adminjs_users ; distribution_name=adminjs ; declare -f cancel_${distribution_name}_users > /dev/null && cancel_${distribution_name}_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /node bin\/accounts\.mjs remove administrator@example\.com editor@example\.com/);
});

test('an app built without --install has no test app: the tools say so and change nothing', () => {
  const p = project('adminjs', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_adminjs_users ; add_adminjs_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log), 'nothing ran in the container');
});

test('the builder refuses a bad name and --add-users without --install, before it changes anything', () => {
  const p = project('adminjs');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const users = bash(`${fn} adminjs_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} adminjs_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the testing hook adds the pack, the tags and the users registry, once', () => {
  const p = project('adminjs');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_adminjs "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/adminjs-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/adminjs-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.doesNotMatch(cucumber, /mailUrl/, 'the test app sends no mail');
  assert.match(cucumber, /administrator: \{ username: 'administrator@example\.com', password: 'dD\.123123ddd' \},/, 'the handle, with the email the sign-in page asks for');
  assert.match(cucumber, /editor: \{ username: 'editor@example\.com', password: 'dD\.123123ddd' \},/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the app');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I log in as "editor"/, 'a first feature');
  assert.match(first.stdout, /the default accounts are in the app \(administrator editor\)/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_adminjs "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_adminjs "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
