#!/usr/bin/env bash

# Docmost for the Webship Workspace: make the open-source wiki (its official image, the community edition, with its
# PostgreSQL and Redis) in a project of its own; with --install the test content of the step pack, and with
# --add-users its default accounts; query its database, restart it, read its log; and wire its step pack into the
# testing setup.
#
# Placed by `plugins.sh --install docmost` in core/scripts/plugins/docmost/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in the project's containers (DDEV by default), never on the host:
#   web       nginx, sending the project's address to the app (WebSockets included: the editor's live copy);
#   docmost   the app, from the official image (port 3000), telemetry and link previews off, no licence key, mail
#             sent nowhere;
#   postgres  its database; redis its queue.
# Each container is capped at 1 GB. The app's secret and database password are in .ddev/.env.docmost, a file only its
# owner reads; a password never goes on a command line.
#
# DDEV has no project type for it, so a project is recognised by a file (.ddev/config.docmost.yaml, written by the
# builder), and four names are the ones the core's tools look for:
#   set_docmost_users          the default accounts               (cmd-tools-add-users.sh <project> docmost)
#   add_docmost_users          write them into the app            (the same tool, and --add-users of the builder)
#   cancel_docmost_users       remove them                        (cmd-tools-cancel-users.sh <project> docmost)
#   testing_configure_docmost  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack the app is tested with and the release line it is required at.
readonly DOCMOST_STEPS_PACKAGE='@webship-js/docmost-steps';
readonly DOCMOST_STEPS_VERSION='^2.0.0';

# The releases of the images: the app, its database and its queue (the ones its own compose file names).
readonly DOCMOST_VERSION="${DOCMOST_VERSION:-0.98.2}";
readonly DOCMOST_DB_IMAGE="${DOCMOST_DB_IMAGE:-postgres:18-alpine}";
readonly DOCMOST_REDIS_IMAGE="${DOCMOST_REDIS_IMAGE:-redis:8-alpine}";

# The name of the workspace the setup makes.
readonly DOCMOST_WORKSPACE_NAME='Webship Wiki';

# The default accounts, the ones a scenario logs in as: administrator is the owner of the workspace (the setup makes
# it); member is a member. Accounts are configuration, created once in the app; a test suite never creates or deletes
# one. The sign-in page asks for the email address.
function set_docmost_users() {
  users=(administrator member);
  local u ;
  for u in "${users[@]}" ; do
    printf -v "user_${u}_name" '%s' "${u}" ;
    printf -v "user_${u}_mail" '%s' "${u}@example.com" ;
    printf -v "user_${u}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='owner' ;
  user_member_role='member' ;
}

# Is this folder a Docmost project? The builder leaves .ddev/config.docmost.yaml in it.
function docmost_is_project() {
  [ -f "${1}/.ddev/config.docmost.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function docmost_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! docmost_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Docmost project (it has no .ddev/config.docmost.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The files the container tool is told about the project: the app, its database and its queue as services, nginx in
# front of the app, the app's secrets, and the plugin's claim.
function docmost_write_ddev_config() {
  local project_path="$1" project_name="$2" ;
  mkdir -p "${project_path}/.ddev/nginx_full" "${project_path}/public" || return 1 ;
  cat > "${project_path}/.ddev/config.docmost.yaml" <<YAMLEOF
# Docmost in this project. Written by the Docmost builder of the workspace; build again rather than editing by hand.
# The web container serves no files of its own: its nginx sends the project's address to the app (the "docmost"
# service, .ddev/docker-compose.docmost.yaml). DOCMOST_URL is where the app answers inside the project.
web_environment:
  - DOCMOST_URL=http://docmost:3000
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.docmost.yaml" <<YAMLEOF
# Written by the Docmost builder of the workspace.
#   docmost   the app, from its official image: the community edition, no licence key, telemetry and link previews
#             off, mail sent nowhere;
#   postgres  its database; redis its queue.
# The secret and the database password are in .ddev/.env.docmost (only its owner reads it). Each container is capped
# at 1 GB.
services:
  web:
    mem_limit: 1g
  postgres:
    image: ${DOCMOST_DB_IMAGE}
    container_name: ddev-\${DDEV_SITENAME}-postgres
    restart: "no"
    env_file:
      - .env.docmost
    mem_limit: 1g
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - docmost-db:/var/lib/postgresql
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U docmost -d docmost"]
      interval: 3s
      retries: 40
      timeout: 3s
  redis:
    image: ${DOCMOST_REDIS_IMAGE}
    container_name: ddev-\${DDEV_SITENAME}-redis
    restart: "no"
    command: ["redis-server", "--appendonly", "yes", "--maxmemory-policy", "noeviction"]
    mem_limit: 1g
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - docmost-redis:/data
    healthcheck:
      test: ["CMD-SHELL", "redis-cli ping | grep -q PONG"]
      interval: 3s
      retries: 40
      timeout: 3s
  docmost:
    image: docker.io/docmost/docmost:${DOCMOST_VERSION}
    container_name: ddev-\${DDEV_SITENAME}-docmost
    restart: "no"
    env_file:
      - .env.docmost
    environment:
      APP_URL: https://\${DDEV_SITENAME}.ddev.site
      PORT: "3000"
      REDIS_URL: redis://redis:6379
      STORAGE_DRIVER: local
      DISABLE_TELEMETRY: "true"
      DISABLE_LINK_PREVIEWS: "true"
      MAIL_DRIVER: smtp
      SMTP_HOST: 127.0.0.1
      SMTP_PORT: "2525"
      MAIL_FROM_ADDRESS: wiki@example.com
      MAIL_FROM_NAME: Wiki
      NODE_OPTIONS: --max-old-space-size=640
    expose:
      - "3000"
    mem_limit: 1g
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    volumes:
      - docmost-storage:/app/data/storage
volumes:
  docmost-db:
  docmost-redis:
  docmost-storage:
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# Written by the Docmost builder of the workspace. Every request goes to the app (the "docmost" service), WebSockets
# included (/socket.io for live updates, /collab for the editor's live copy). DDEV's router ends HTTPS and forwards
# plain HTTP here, so the app is told the scheme the router forwarded.
map $http_x_forwarded_proto $forwarded_scheme {
    default $http_x_forwarded_proto;
    ''      $scheme;
}
map $http_upgrade $connection_upgrade {
    default upgrade;
    ''      close;
}
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    include /etc/nginx/monitoring.conf;
    error_log /dev/stdout info;
    access_log /var/log/nginx/access.log;
    client_max_body_size 64m;
    resolver 127.0.0.11 valid=10s ipv6=off;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto $forwarded_scheme;
    proxy_set_header X-Forwarded-Host $host;
    proxy_set_header X-Forwarded-Port 443;
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection $connection_upgrade;
    proxy_http_version 1.1;
    proxy_read_timeout 300;
    location / {
        set $app http://docmost:3000;
        proxy_pass $app;
        proxy_buffering off;
    }
}
NGINXEOF
  printf '%s\n' '<!doctype html><title>Wiki</title><p>Every request of this project goes to the wiki.</p>' > "${project_path}/public/index.html" ;
  # The app's secret and the database password, made once, in a file only its owner reads.
  if [ ! -s "${project_path}/.ddev/.env.docmost" ] ; then
    ( umask 077 ; python3 - > "${project_path}/.ddev/.env.docmost" <<'PYEOF'
import secrets
db = secrets.token_hex(16)
print("\n".join([
    "APP_SECRET=" + secrets.token_hex(32),
    "DATABASE_URL=postgresql://docmost:" + db + "@postgres:5432/docmost?schema=public",
    "POSTGRES_USER=docmost", "POSTGRES_DB=docmost", "POSTGRES_PASSWORD=" + db,
]))
PYEOF
    ) || return 1 ;
  fi
}

# The name of a container of the project (ddev-<project>-<service>), from the project's own config.
function docmost_container() {
  local name ;
  name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' .ddev/config.yaml | head -n 1)" ;
  echo "ddev-${name:-${PROJECT_NAME}}-${1:-docmost}" ;
}

# A Node.js script run in the app's container, read from stdin (a password in it never goes on a command line). It
# talks to the app at http://localhost:3000; `password` is the workspace's shared password, `workspaceName` the name of
# the workspace the setup makes, `accounts` the default accounts ([{ name, email, role }]).
function docmost_node() {
  set_docmost_users ;
  local u n m r list="" ;
  for u in "${users[@]}" ; do
    n="user_${u}_name"; m="user_${u}_mail"; r="user_${u}_role";
    list="${list}{ name: \"${!n}\", email: \"${!m}\", role: \"${!r:-member}\" }, " ;
  done
  {
    printf 'const password = %s;\n' "$(DOCMOST_PW="${user_administrator_password}" python3 -c 'import json,os; print(json.dumps(os.environ["DOCMOST_PW"]))')" ;
    printf 'const workspaceName = %s;\n' "$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "${DOCMOST_WORKSPACE_NAME}")" ;
    printf 'const accounts = [%s];\n' "${list}" ;
    printf '%s\n' "$1" ;
  } | docker exec -i -w /app "$(docmost_container)" node - ;
}

# A query on the app's database, read from stdin; the rows unaligned, one a line.
function docmost_sql() {
  printf '%s\n' "$1" | docker exec -i "$(docmost_container postgres)" psql -U docmost -d docmost -qAt -v ON_ERROR_STOP=1 ;
}

# The part of every script that talks to the app's API: `call(path, body, allow)` posts with the session it holds
# (the first one the app sets), and `items(answer)` reads a list.
readonly DOCMOST_API_JS='
const base = "http://localhost:3000/api";
let cookie = "";
async function call(path, body, allow = []) {
  const res = await fetch(base + path, { method: "POST", headers: { "content-type": "application/json", cookie }, body: JSON.stringify(body || {}) });
  const token = (res.headers.getSetCookie ? res.headers.getSetCookie() : []).map((c) => c.split(";")[0]).find((c) => c.startsWith("authToken="));
  if (token && !cookie) cookie = token;
  const text = await res.text();
  if (!res.ok && !allow.includes(res.status)) throw new Error(`${path}: ${res.status} ${text.slice(0, 200)}`);
  let parsed = text; try { parsed = JSON.parse(text); parsed = parsed && parsed.data !== undefined ? parsed.data : parsed; } catch {}
  return { status: res.status, data: parsed };
}
const items = (r) => (r.data && r.data.items) || [];
const owner = accounts.find((a) => a.role === "owner");
async function ownerSession() {
  const setup = await call("/auth/setup", { workspaceName, name: owner.name, email: owner.email, password }, [401, 403, 404]);
  if (setup.status === 200) console.log(`  made the workspace ${workspaceName} and its owner ${owner.email}`);
  else await call("/auth/login", { email: owner.email, password });
}
';

# Wait until the app answers.
function docmost_wait() {
  local i ;
  for i in $(seq 1 150) ; do
    if docker exec "$(docmost_container)" node -e 'fetch("http://localhost:3000/api/health").then(r=>process.exit(r.ok?0:1),()=>process.exit(1))' > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 2 ;
  done
  echo "The app did not answer; the last lines of its log:" ;
  ddev logs -s docmost --tail 30 < /dev/null 2>&1 | tail -30 ;
  return 1 ;
}

# The release of the app.
function docmost_release() {
  docker exec "$(docmost_container)" node -p 'require("/app/apps/server/package.json").version' 2>/dev/null || echo 'not answering' ;
}

# Does the instance have its workspace yet (or does it show the setup form)?
function docmost_has_workspace() {
  [ "$(docmost_sql 'select count(*) from workspaces;' 2>/dev/null)" != "0" ] ;
}

# The test content of the step pack: the space "Handbook" (slug handbook) with the pages "Getting started" (with
# "Install" under it) and "Release notes", the group "Everyone" as its writers. The app makes the space "General" at
# the setup. The scenarios read these and leave them as they are. The setup is made first when the instance has none
# (its owner is the default account administrator).
function docmost_add_test_content() {
  docmost_node "${DOCMOST_API_JS}"'
(async () => {
  await ownerSession();
  let space = items(await call("/spaces", { limit: 100 })).find((s) => s.slug === "handbook");
  if (!space) {
    space = (await call("/spaces/create", { name: "Handbook", slug: "handbook", description: "How the team works" })).data;
    const everyone = items(await call("/groups", { limit: 100 })).find((g) => g.name === "Everyone");
    await call("/spaces/members/add", { spaceId: space.id, role: "writer", userIds: [], groupIds: [everyone.id] });
    const page = async (title, content, parentPageId) => (await call("/pages/create", { spaceId: space.id, title, content, format: "markdown", ...(parentPageId ? { parentPageId } : {}) })).data;
    const start = await page("Getting started", "Welcome to the handbook.\n\n## First steps\n\nRead the install guide, then the release notes.");
    await page("Install", "Install the tools the team uses.", start.id);
    await page("Release notes", "What changed in each release.");
  }
  console.log("  the space Handbook (handbook): Getting started (Install), Release notes; Everyone can edit");
})().catch((e) => { console.error(e.message); process.exit(1); });
' ;
}

# Was the test content added (--install)? The app then has the space "handbook".
function docmost_is_installed() {
  [ "$(docmost_sql "select count(*) from spaces where slug = 'handbook' and deleted_at is null;" 2>/dev/null)" = "1" ] ;
}

# Build a Docmost project from nothing: the containers; with --add-users the workspace and the default accounts, with
# --install the test content of the step pack (and the workspace, owned by administrator). With neither, the app shows
# its setup form.
function docmost_build() {
  trim_project_name ;
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the app." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;
  # nginx in the web container (in front of the app), no database container of DDEV's.
  ddev config --project-type=php --docroot=public --webserver-type=nginx-fpm --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  docmost_write_ddev_config "${project_path}" "${PROJECT_NAME}" || exit 1 ;
  ddev_up start -y || exit 1 ;
  docmost_wait || exit 1 ;
  if [ "${ADD_USERS}" == 'yes' ] ; then
    set_docmost_users ;
    add_docmost_users || exit 1 ;
    cd "${project_path}" || exit 1 ;
  fi
  if [ "${INSTALL}" == 'yes' ] ; then
    docmost_add_test_content || { echo "The test content could not be made." ; exit 1 ; } ;
  fi
  echo "${doc_name} ${PROJECT_NAME} has been built: Docmost $(docmost_release)." ;
  if docmost_has_workspace ; then
    echo "Go to https://${PROJECT_NAME}.ddev.site (administrator@example.com, the workspace's shared password)" ;
  else
    echo "Go to https://${PROJECT_NAME}.ddev.site: the app shows its setup form (build with --add-users to make the accounts)" ;
  fi
  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Write the default accounts into the app. The workspace and its owner are made by the setup when the instance has
# none; an account that is there already gets its name, its role and its password back (a bcrypt hash made in the
# app's container with the app's own bcrypt, written to its row through a pipe); a missing one is invited and accepts
# the invitation with the link the API gives (no mail leaves the project).
function add_docmost_users() {
  docmost_enter_project || return 1 ;
  local u n m r ;
  for u in "${users[@]}" ; do
    n="user_${u}_name"; m="user_${u}_mail"; r="user_${u}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!n}";
    echo "          Email: ${!m}";
    echo "           Role: ${!r:-member}";
    echo " ================================================================= ";
  done
  docmost_sql "$(docmost_node '
const { createRequire } = require("module");
const bcrypt = createRequire("/app/apps/server/package.json")("bcrypt");
(async () => {
  const hash = await bcrypt.hash(password, 12);
  for (const a of accounts) {
    process.stdout.write(`update users set name = $q$${a.name}$q$, role = $q$${a.role}$q$, password = $q$${hash}$q$, deactivated_at = null, deleted_at = null where email = $q$${a.email}$q$;\n`);
  }
})();
')" > /dev/null || { cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ; } ;
  docmost_node "${DOCMOST_API_JS}"'
(async () => {
  await ownerSession();
  const members = items(await call("/workspace/members", { limit: 100 }));
  for (const a of accounts.filter((x) => x.role !== "owner")) {
    if (members.some((m) => m.email === a.email)) continue;
    const role = a.role === "admin" ? "admin" : "member";
    await call("/workspace/invites/create", { emails: [a.email], role, groupIds: [] });
    const invitation = items(await call("/workspace/invites", { limit: 100 })).find((i) => i.email === a.email);
    const link = await call("/workspace/invites/link", { invitationId: invitation.id });
    const token = new URL(link.data.inviteLink).searchParams.get("token");
    const saved = cookie; cookie = "";
    await call("/workspace/invites/accept", { invitationId: invitation.id, name: a.name, password, token });
    cookie = saved;
    console.log(`  ${a.email}: invited and joined`);
  }
})().catch((e) => { console.error(e.message); process.exit(1); });
' || { cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ; } ;
  echo "The password is the workspace's shared test password; each account signs in with its email address." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Remove the default accounts from the workspace, all but its owner (the app keeps it): the owner removes them through
# the app's own API.
function cancel_docmost_users() {
  docmost_enter_project || return 1 ;
  echo "  administrator: kept (the owner of the workspace)" ;
  docmost_node "${DOCMOST_API_JS}"'
(async () => {
  await ownerSession();
  const members = items(await call("/workspace/members", { limit: 100 }));
  for (const a of accounts.filter((x) => x.role !== "owner")) {
    const m = members.find((x) => x.email === a.email);
    if (!m) continue;
    await call("/workspace/members/delete", { userId: m.id });
    console.log(`  ${a.email}: removed`);
  }
})().catch((e) => { console.error(e.message); process.exit(1); });
' ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# What the app holds, one sorted line each, to compare test runs.
function docmost_counts() {
  docmost_sql "
select 'accounts: ' || coalesce(string_agg(email || '(' || role || case when deactivated_at is null then '' else ',deactivated' end || ')', ' ' order by email), 'none') from users where deleted_at is null;
select 'groups: ' || coalesce(string_agg(g.name || '(' || (select count(*) from group_users gu where gu.group_id = g.id) || ')', ' ' order by g.name), 'none') from groups g;
select 'spaces: ' || coalesce(string_agg(s.name || '(' || s.slug || case when s.deleted_at is null then '' else ',trash' end || ')', ' ' order by s.slug), 'none') from spaces s;
select 'pages: ' || coalesce(string_agg(s.slug || '/' || coalesce(pp.title, '') || '/' || p.title || case when p.deleted_at is null then '' else ',trash' end, ' ' order by s.slug, coalesce(pp.title, ''), p.title), 'none') from pages p join spaces s on s.id = p.space_id left join pages pp on pp.id = p.parent_page_id;
select 'comments: ' || count(*) from comments;
select 'shares: ' || count(*) from shares;
select 'favorites: ' || count(*) from favorites;
select 'invitations: ' || coalesce(string_agg(email || '(' || role || ')', ' ' order by email), 'none') from workspace_invitations;
" ;
}

# What cmd-tools-docmost-cli.sh does: the first of --sql, --restart, --logs, --counts, --add-users, --cancel-users
# that was asked for; with none of them, what the app is.
function docmost_cli_tool() {
  trim_project_name ;
  docmost_enter_project || exit 1 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi
  if [ ! "${SQL}" == '_none_' ] ; then
    # A query on the app's database, in its database container (read from stdin, never a command line).
    docmost_sql "${SQL}" ;
    exit $? ;
  fi
  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null || exit 1 ;
    docmost_wait || exit 1 ;
    echo "Docmost $(docmost_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s docmost --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    docmost_counts || exit 1 ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_docmost_users ;
    add_docmost_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_docmost_users ;
    cancel_docmost_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Docmost $(docmost_release) at https://${PROJECT_NAME}.ddev.site" ;
    if ! docmost_has_workspace ; then echo "Workspace: none yet (the app shows its setup form; --add-users makes it)" ;
    elif docmost_is_installed ; then echo "Test content: ${DOCMOST_STEPS_PACKAGE}" ; else echo "Test content: none (build again with --install)" ; fi
    echo "Holds:" ;
    docmost_counts ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

function testing_configure_docmost() {
  local project_path="$1";
  docmost_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Docmost: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Docmost step pack (${DOCMOST_STEPS_PACKAGE} ${DOCMOST_STEPS_VERSION}).";
  set_docmost_users ;
  local registry="" user user_name user_mail user_password ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}|${!user_name}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${DOCMOST_STEPS_PACKAGE}" "${DOCMOST_STEPS_VERSION}" "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, registry, address = sys.argv[1:6]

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
            pad + "// The pack's assertions that must fail and the setup of a new instance are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail and not @first-run',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail and the setup out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to the email address the sign-in page asks for and",
        pad + "// the name the app shows (the default accounts: cmd-tools-docmost-cli.sh --add-users).",
        pad + "// WEBSHIP_USER_<HANDLE>_USERNAME and _PASSWORD replace them.",
        pad + "users: {",
    ]
    for handle, mail, password, name in rows:
        additions.append(pad + "  %s: { username: '%s', password: '%s', name: '%s' }," % (handle, mail, password, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if not re.search(r"^[ \t]*wiki:[ \t]*\{", src, re.M):
    additions += [
        pad + "// The settings of the step pack: a scenario of an account this run signed in already starts from that",
        pad + "// session; the seconds between two reads of the app's API by a step that waits for the app's own schedule.",
        pad + "wiki: { reuseSessions: true, pollEvery: 3 },",
    ]
    print('  cucumber.js: the settings of the step pack (wiki)')
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The browser logs "Failed to load resource ... status of 401" for a wrong password and the like, and a WebSocket the
# app closes when a page closes.
m = re.search(r"ignore:[ \t]*'([^']*)'", src)
if m and 'WebSocket' not in m.group(1):
    noise = 'status of (400|401|403|404)|WebSocket'
    src = src[:m.start(1)] + (m.group(1) + '|' + noise if m.group(1) else noise) + src[m.end(1):]
    print('  cucumber.js: the browser noise of the app left out (%s)' % noise)

placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the app yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/docmost/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts, the spaces and the pages" ;
  fi
}
