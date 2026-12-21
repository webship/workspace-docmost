#!/usr/bin/env bash

# workspace-name: Docmost (an open-source wiki)

# Installed by the Docmost plugin (plugins.sh --install docmost); __WORKSPACE__ is the workspace it was
# installed into.
#
# Build an open-source wiki in containers: Docmost from its official image (the community edition, no licence key,
# telemetry off) at https://<name>.ddev.site, with its PostgreSQL and Redis, each container capped at 1 GB. With
# --add-users the workspace and its default accounts administrator (the owner) and member; with --install the test
# content of the step pack. With neither, the app shows its setup form.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="docmost";
distribution_title="Docmost";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} app in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/docmost/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/docmost/args/arg-docmost.sh || exit 1 ;

shift $#;

docmost_build ;
