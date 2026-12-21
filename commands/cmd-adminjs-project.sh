#!/usr/bin/env bash

# workspace-name: AdminJS (an admin panel app, with the test app)

# Installed by the AdminJS plugin (plugins.sh --install adminjs); __WORKSPACE__ is the workspace it was installed into.
#
# Build an AdminJS app in containers: a generic project at https://<name>.ddev.site with Node.js 24 and a daemon that
# serves the app on port 3000 in production mode. With --install the test app of the step pack (an Express app with
# AdminJS 7: Books, Authors and Categories, the Publish and Unpublish actions of a book, a dashboard and the sign-in of
# the authenticated router); with --add-users its default accounts administrator and editor.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="adminjs";
distribution_title="AdminJS";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build an ${distribution_title} app in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/adminjs/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/adminjs/args/arg-adminjs.sh || exit 1 ;

shift $#;

adminjs_build ;
