#!/usr/bin/env bash

# Installed by the Docmost plugin (plugins.sh --install docmost); __WORKSPACE__ is the workspace it was
# installed into.
#
# The tools of a Docmost app of this workspace, in its containers: what the app is, a query on its database, a
# restart, the app's log, what the app holds, and the default accounts.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="docmost";

ARGPARSE_DESCRIPTION="The tools of a Docmost app of __WORKSPACE__: status, a query on its database, a restart, the log, what it holds, the default accounts"
source ${WORKSPACE_SCRIPTS}/plugins/docmost/args/arg-docmost-cli.sh || exit 1 ;

shift $#;

docmost_cli_tool ;
