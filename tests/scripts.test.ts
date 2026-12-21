import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-docmost.sh');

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
      javascript: {
        ignore: '',                                  // WEBSHIP_JS_ERROR_IGNORE
      },
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app
 * of this plugin has the builder's .ddev/config.docmost.yaml.
 */
function project(kind: 'docmost' | 'drupal') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'docmost-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'php'}\n`);
  if (kind === 'docmost') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.docmost.yaml'), 'web_environment:\n  - DOCMOST_URL=http://docmost:3000\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.22' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'docmost');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced, and `ddev` and `docker` replaced by recorders of their command lines.
 * `docker exec -i` (a script the app's Node.js or its database reads from stdin) records what it was given
 * (DOCKER_STDIN), as the container would read it, and answers what it would print.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; return 0 ; }',
    'docker() {',
    '  echo "docker $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ "$1" = exec ] && [ "$2" = -i ] ; then cat >> "${DOCKER_STDIN:-/dev/null}" ; echo "yes" ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: the first account and a member, at example addresses, with a password the app accepts', () => {
  const r = bash('set_docmost_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'member']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['owner', 'member']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.match(password, /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$/, 'upper and lower case, a number and a symbol');
  }
});

test('writing the accounts sends the password in the scripts the containers read from stdin, never on a command line', () => {
  const p = project('docmost');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_docmost_users ; add_docmost_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DOCKER_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.doesNotMatch(r.stdout, /dD\.123123ddd/, 'no password in the output');
  assert.match(recorded, /docker exec -i -w \/app ddev-site1-docmost node -/, 'the script runs in the app\'s container');
  assert.match(recorded, /docker exec -i ddev-site1-postgres psql -U docmost -d docmost/, 'the hash goes to the database container on stdin');
  const script = fs.readFileSync(stdin, 'utf8');
  assert.match(script, /const password = "dD\.123123ddd";/, 'the password travels in the script');
  assert.match(script, /\{ name: "administrator", email: "administrator@example\.com", role: "owner" \}/);
  assert.match(script, /\{ name: "member", email: "member@example\.com", role: "member" \}/);
  assert.match(script, /bcrypt\.hash\(password, 12\)/, 'the app\'s own bcrypt makes the hash');
  assert.match(script, /\/workspace\/invites\/accept/, 'a missing member accepts an invitation, through the app\'s own API');
});

test('cancelling the default accounts removes the member and keeps the owner', () => {
  const p = project('docmost');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_docmost_users ; distribution_name=docmost ; declare -f cancel_${distribution_name}_users > /dev/null && cancel_${distribution_name}_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DOCKER_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const script = fs.readFileSync(stdin, 'utf8');
  assert.match(script, /accounts\.filter\(\(x\) => x\.role !== "owner"\)/, 'the owner is never removed');
  assert.match(script, /\/workspace\/members\/delete/);
  assert.match(r.stdout, /administrator: kept/);
});

test('the builder refuses a bad name before it changes anything', () => {
  const p = project('docmost');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const name = bash(`${fn} docmost_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  assert.doesNotMatch(name.stdout, /dropped/, 'nothing was dropped');
});

test('the project files: the app, its database and queue, nginx in front, the secrets, the claim', () => {
  const p = project('docmost');
  const r = bash(`docmost_write_ddev_config "${p.dir}" site1`);
  assert.strictEqual(r.status, 0, r.stderr);
  const compose = fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.docmost.yaml'), 'utf8');
  assert.match(compose, /image: docker\.io\/docmost\/docmost:0\.98\.2/);
  assert.match(compose, /image: postgres:18-alpine/);
  assert.match(compose, /image: redis:8-alpine/);
  assert.match(compose, /container_name: ddev-\$\{DDEV_SITENAME\}-docmost/, 'the compose variable is written for the container tool, not expanded');
  assert.match(compose, /APP_URL: https:\/\/\$\{DDEV_SITENAME\}\.ddev\.site/);
  assert.match(compose, /DISABLE_TELEMETRY: "true"/);
  assert.doesNotMatch(compose, /docker\.sock:/, 'no socket is mounted');
  const env = path.join(p.dir, '.ddev', '.env.docmost');
  assert.strictEqual((fs.statSync(env).mode & 0o777).toString(8), '600', 'the secrets file is the owner\'s only');
  assert.match(fs.readFileSync(env, 'utf8'), /^APP_SECRET=[0-9a-f]{64}$/m);
  assert.match(fs.readFileSync(env, 'utf8'), /^DATABASE_URL=postgresql:\/\/docmost:[0-9a-f]{32}@postgres:5432\/docmost\?schema=public$/m);
  const nginx = fs.readFileSync(path.join(p.dir, '.ddev', 'nginx_full', 'nginx-site.conf'), 'utf8');
  assert.match(nginx, /set \$app http:\/\/docmost:3000;/);
  assert.match(nginx, /proxy_set_header Connection \$connection_upgrade;/, 'WebSockets pass');
  assert.ok(fs.existsSync(path.join(p.dir, '.ddev', 'config.docmost.yaml')));
});

test('the testing hook adds the pack, the tags, the users registry and the settings, once', () => {
  const p = project('docmost');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_docmost "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/docmost-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/docmost-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail and not @first-run',/);
  assert.match(cucumber, /administrator: \{ username: 'administrator@example\.com', password: 'dD\.123123ddd', name: 'administrator' \},/, 'the handle, with the email the sign-in page asks for');
  assert.match(cucumber, /member: \{ username: 'member@example\.com', password: 'dD\.123123ddd', name: 'member' \},/);
  assert.match(cucumber, /wiki: \{ reuseSessions: true, pollEvery: 3 \},/);
  assert.match(cucumber, /ignore: '[^']*status of \(400\|401\|403\|404\)\|WebSocket'/, 'the browser noise of the app left out');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the app');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I am logged in as "member"/, 'a first feature');
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_docmost "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_docmost "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
