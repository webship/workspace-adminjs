#!/usr/bin/env bash

# Installed by the AdminJS plugin (plugins.sh --install adminjs); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of an AdminJS app of this workspace, in its container: what the app is, npm in its folder, a restart,
# the log, what the test app holds, and the default accounts.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="adminjs";

ARGPARSE_DESCRIPTION="The tools of an AdminJS app of __WORKSPACE__: status, npm, a restart, the log, the default accounts"
source ${WORKSPACE_SCRIPTS}/plugins/adminjs/args/arg-adminjs-cli.sh || exit 1 ;

shift $#;

adminjs_cli_tool ;
