#!/usr/bin/env bash

# AdminJS for the Webship Workspace: make an admin panel app (an Express app with AdminJS 7 and its
# Express plugin), with --install the test app of the step pack (a small library admin: Books,
# Authors and Categories, the Publish and Unpublish actions of a book, a dashboard of its own and
# the sign-in of the plugin's authenticated router), served in production mode; run npm on it, add
# its accounts, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install adminjs` in core/scripts/plugins/adminjs/functions/, where
# bootstrap sources it after the core's own functions. Everything runs in the project's container
# (DDEV by default), never on the host: the app is at the project's root (server.mjs, its packages
# in node_modules, its data in data/), and the web container serves it as a daemon on port 3000. The
# router sends the project's address to it.
#
# DDEV has no project type for AdminJS, so an AdminJS project is recognised by a file
# (.ddev/config.adminjs.yaml, written by the builder), and four names are the ones the core's tools
# look for:
#   set_adminjs_users          the default accounts               (cmd-tools-add-users.sh <project> adminjs)
#   add_adminjs_users          write them into the app            (the same tool, and --add-users of the builder)
#   cancel_adminjs_users       remove them                        (cmd-tools-cancel-users.sh <project> adminjs)
#   testing_configure_adminjs  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack an AdminJS app is tested with, the release line it is required at, and where the
# test app comes from: the pack's site/ folder, from npm, or from the tarball or folder
# ADMINJS_STEPS_SOURCE names.
readonly ADMINJS_STEPS_PACKAGE='@webship-js/adminjs-steps';
readonly ADMINJS_STEPS_VERSION='^2.0.0';

# The port the app's server listens on in the web container.
readonly ADMINJS_PORT='3000';

# The default accounts, the ones a scenario logs in as, each with the role of its name:
# administrator does everything (deletes, Delete all, the Publish and Unpublish actions), editor
# creates and edits records but may not delete one or run those actions. Accounts are configuration,
# created once in the app; a test suite never creates or deletes one. The sign-in page asks for the
# email, and the account box at the top of the admin shows it.
function set_adminjs_users() {
  users=(administrator editor);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
    printf -v "user_${user}_role" '%s' "${user}" ;
    printf -v "user_${user}_fullname" '%s' "${user^}" ;
  done
}

# Is this folder an AdminJS project? The builder leaves .ddev/config.adminjs.yaml in it.
function adminjs_is_project() {
  [ -f "${1}/.ddev/config.adminjs.yaml" ] ;
}

# Was the test app of the step pack added (--install)? It brings server.mjs and bin/accounts.mjs.
function adminjs_is_installed() {
  [ -f "${1}/server.mjs" ] && [ -f "${1}/bin/accounts.mjs" ] ;
}

# Go to the project a tool was asked about, or say why not.
function adminjs_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! adminjs_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not an AdminJS project (it has no .ddev/config.adminjs.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the app: the router sends the project's address to the
# app's server on port 3000, which the web container runs as a daemon. The web container is capped at
# 1 GB (the app needs about 150 MB; the bundle of its components at the start a little more).
function adminjs_write_ddev_config() {
  local project_path="$1";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.adminjs.yaml" <<YAMLEOF
# AdminJS in this project. Written by the AdminJS builder of the workspace; build again rather than
# editing by hand. The web container serves no files of its own: the router sends ports 80 and 443
# of the project's address to the app's server on port ${ADMINJS_PORT}, which the web container runs
# as a daemon.
web_extra_exposed_ports:
  - name: admin
    container_port: ${ADMINJS_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: admin
    command: "bash /var/www/html/.ddev/adminjs-serve.sh"
    directory: /var/www/html
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.adminjs-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the AdminJS builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.ddev/adminjs-serve.sh" <<'SHEOF'
#!/usr/bin/env bash
# Serves the app on port 3000 in production mode, with its data in data/. Before the app and all its
# packages are there (npm ci writes node_modules/.package-lock.json last) it stops at once: the
# builder starts it again when they are. Written by the AdminJS builder of the workspace.
cd /var/www/html && [ -f server.mjs ] && [ -f node_modules/.package-lock.json ] || exit 1
export NODE_ENV=production PORT=3000 DATA=/var/www/html/data
exec node server.mjs
SHEOF
  chmod +x "${project_path}/.ddev/adminjs-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for
# input when a builder runs in the background.
function adminjs_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the admin panel in the project.
function adminjs_release() {
  python3 -c "import json; print(json.load(open('node_modules/adminjs/package.json'))['version'])" 2>/dev/null || echo 'not installed' ;
}

# Start the app's server again.
function adminjs_restart() {
  ddev exec "supervisorctl restart webextradaemons:admin >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the app answers on its own port: curl asks again every two seconds until it answers,
# for up to plugin_adminjs_wait seconds (core/config/plugin.adminjs.settings.yml, 180 by default).
function adminjs_wait() {
  local limit="${plugin_adminjs_wait:-180}" ;
  [[ "${limit}" =~ ^[1-9][0-9]*$ ]] || limit=180 ;
  if ddev exec "curl -fsS -o /dev/null --retry ${limit} --retry-delay 2 --retry-all-errors --retry-max-time ${limit} --max-time 10 http://127.0.0.1:${ADMINJS_PORT}/health" < /dev/null > /dev/null 2>&1 ; then
    return 0 ;
  fi
  echo "The app did not answer within ${limit} s; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The test app of the step pack (its site/ folder) into .webship-test-app/ of the project: from the
# tarball or folder ADMINJS_STEPS_SOURCE names, else from npm at the release line of this plugin (npm
# runs in the web container).
function adminjs_fetch_test_app() {
  local project_path="$1" dir="$1/.webship-test-app" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${ADMINJS_STEPS_SOURCE:-}" ] && [ -d "${ADMINJS_STEPS_SOURCE}/site" ] ; then
    cp -a "${ADMINJS_STEPS_SOURCE}/site/." "${dir}/" || return 1 ;
  elif [ -n "${ADMINJS_STEPS_SOURCE:-}" ] && [ -f "${ADMINJS_STEPS_SOURCE}" ] ; then
    tar -xzf "${ADMINJS_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-adminjs-steps-*.tgz && npm pack --silent '${ADMINJS_STEPS_PACKAGE}@${ADMINJS_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-adminjs-steps-*.tgz -C /var/www/html/.webship-test-app --strip-components=2 package/site && rm -f webship-js-adminjs-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/server.mjs" ] || { echo "The test app of ${ADMINJS_STEPS_PACKAGE} has no server.mjs." ; return 1 ; } ;
}

# The test app of the step pack at the project's root: its server, its store, its dashboard
# component, its tools (bin/) and its seed data, then its packages from its lock file.
function adminjs_add_test_app() {
  local project_path="$1" ;
  adminjs_fetch_test_app "${project_path}" || { echo "The test app could not be fetched from ${ADMINJS_STEPS_PACKAGE}." ; return 1 ; } ;
  rm -rf "${project_path}/bin" "${project_path}/components" "${project_path}/store" "${project_path}/node_modules" "${project_path}/.adminjs" "${project_path}/data" ;
  cp -a "${project_path}/.webship-test-app/." "${project_path}/" || return 1 ;
  rm -rf "${project_path}/.webship-test-app" ;
  echo "Installing the packages of the app from its lock file (npm ci)." ;
  adminjs_exec 'cd /var/www/html && npm ci --omit=dev --no-audit --no-fund' || { echo "npm ci failed." ; return 1 ; } ;
}

# Build an AdminJS app from nothing: the container, and with --install the test app of the step
# pack, served in production mode (with its accounts when asked for).
function adminjs_build() {
  trim_project_name ;
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the app." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the accounts live in the test app." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  adminjs_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the app's own server answers.
  adminjs_ddev_locked ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  adminjs_write_ddev_config "${project_path}" || exit 1 ;
  adminjs_ddev_locked ddev_up start -y || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    adminjs_add_test_app "${project_path}" || exit 1 ;
    adminjs_restart ;
    adminjs_wait || exit 1 ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_adminjs_users ;
      add_adminjs_users || exit 1 ;
      cd "${project_path}" || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: AdminJS $(adminjs_release), the test app of ${ADMINJS_STEPS_PACKAGE}, production mode." ;
    echo "Go to https://${PROJECT_NAME}.ddev.site/admin" ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built: the container of an AdminJS app (Node.js $(ddev_nodejs_version)), with no app yet." ;
    echo "Put an Express app with AdminJS at the project's root (server.mjs on port ${ADMINJS_PORT}) and serve it with: bash cmd-tools-adminjs-cli.sh ${PROJECT_NAME} --restart" ;
    echo "Or build again with --install for the test app." ;
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch /admin ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Write the accounts into the test app: bin/accounts.mjs reads a file only its owner may read (and
# deletes it), so the password never goes on a command line; it keeps a hash only. $1 is add or cancel.
function adminjs_write_accounts() {
  local action="$1" user m g f list="" first p ;
  if [ "${action}" == 'cancel' ] ; then
    for user in "${users[@]}" ; do m="user_${user}_mail"; list="${list} ${!m}" ; done
    adminjs_exec "cd /var/www/html && node bin/accounts.mjs remove${list}" ;
    return $? ;
  fi
  for user in "${users[@]}" ; do
    m="user_${user}_mail"; g="user_${user}_role"; f="user_${user}_fullname";
    list="${list:+${list},}{\"email\":\"${!m}\",\"fullName\":\"${!f:-${user}}\",\"role\":\"${!g:-${user}}\"}" ;
  done
  first="${users[0]}" ; p="user_${first}_password" ;
  local password_json ;
  password_json="$(printf '%s' "${!p}" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" ;
  (umask 077 ; printf '{"password":%s,"accounts":[%s]}\n' "${password_json}" "${list}" > .ddev/adminjs-accounts.json) || return 1 ;
  adminjs_exec 'cd /var/www/html && node bin/accounts.mjs add .ddev/adminjs-accounts.json' ;
  local rc=$? ;
  rm -f .ddev/adminjs-accounts.json ;
  return ${rc} ;
}

# Write the default accounts into the app; an account that is there already gets its name, role and
# password back. The app must have the test app (--install).
function add_adminjs_users() {
  adminjs_enter_project || return 1 ;
  if ! adminjs_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no test app, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user m n g ;
  for user in "${users[@]}" ; do
    n="user_${user}_name"; m="user_${user}_mail"; g="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!n}";
    echo "          Email: ${!m}";
    echo "           Role: ${!g:-${user}}";
    echo " ================================================================= ";
  done
  echo "The password is the workspace's shared test password." ;
  adminjs_write_accounts add ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Remove the default accounts from the app.
function cancel_adminjs_users() {
  adminjs_enter_project || return 1 ;
  if ! adminjs_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no test app, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  adminjs_write_accounts cancel ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What the test app holds, one line each: the accounts (email, role) and the records of each resource.
function adminjs_counts() {
  adminjs_exec 'cd /var/www/html && node bin/counts.mjs' ;
}

# What cmd-tools-adminjs-cli.sh does: the first of --npm, --restart, --logs, --counts, --add-users,
# --cancel-users that was asked for; with none of them, what the app is.
function adminjs_cli_tool() {
  trim_project_name ;
  adminjs_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    adminjs_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${NPM}" == '_none_' ] ; then
    # Unquoted on purpose: --npm "ls adminjs" is a command and its arguments.
    adminjs_exec "cd /var/www/html && npm ${NPM}" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    adminjs_restart ;
    adminjs_wait || exit 1 ;
    echo "AdminJS $(adminjs_release): served again at https://${PROJECT_NAME}.ddev.site/admin" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    if ! adminjs_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no test app." ; exit 1 ; fi
    adminjs_counts || exit 1 ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_adminjs_users ;
    add_adminjs_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_adminjs_users ;
    cancel_adminjs_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: AdminJS $(adminjs_release) at https://${PROJECT_NAME}.ddev.site/admin" ;
    echo "" ;
    if adminjs_is_installed . ; then echo "Test app: ${ADMINJS_STEPS_PACKAGE}" ; else echo "Test app: none (the container only)" ; fi
    echo "Served: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${ADMINJS_PORT}/health" < /dev/null > /dev/null 2>&1 && echo 'answering' || echo 'not answering: serve it again with --restart')" ;
    if adminjs_is_installed . ; then
      echo "Holds:" ;
      adminjs_counts ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an AdminJS project. The core's testing_configure calls this in
# the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not AdminJS it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own,
# gives cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the
# users registry of the default accounts (a handle a scenario reads, mapped to the email the sign-in
# page asks for), and the address of the app, and writes a first feature when the project has none of
# its own. Every part is skipped when it is already there, so a second run adds what the first missed
# and never resets a suite. The suite lives in tests/ of the project, next to the app.
function testing_configure_adminjs() {
  local project_path="$1";
  adminjs_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  AdminJS: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the AdminJS step pack (${ADMINJS_STEPS_PACKAGE} ${ADMINJS_STEPS_VERSION}).";
  set_adminjs_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${ADMINJS_STEPS_PACKAGE}" "${ADMINJS_STEPS_VERSION}" "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, registry, address = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on. The
# project's package.json is the app's too (the app is at the project's root): only the dev
# dependencies change.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to the email the sign-in page asks for (the",
        pad + "// default accounts: cmd-tools-adminjs-cli.sh --add-users). WEBSHIP_USER_<HANDLE>_USERNAME and",
        pad + "// _PASSWORD replace them.",
        pad + "users: {",
    ]
    for handle, email, password in rows:
        additions.append(pad + "  %s: { username: '%s', password: '%s' }," % (handle, email, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the app yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/adminjs/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, the accounts in their roles, a list and a record" ;
  fi

  # The scenarios log in as the default accounts: make sure an app with the test app has them.
  if adminjs_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && adminjs_write_accounts add > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the app (${users[*]})" ;
    else
      echo "  the default accounts could not be written: add them with cmd-tools-adminjs-cli.sh ${PROJECT_NAME:-<name>} --add-users" ;
    fi
  else
    echo "  the app was built without --install: it has no test app, and the step pack's scenarios need it" ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_adminjs_lock_wait seconds
# (core/config/plugin.adminjs.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function adminjs_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_adminjs_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
