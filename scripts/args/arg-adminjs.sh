#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the test app of the step pack (an Express app with AdminJS 7: Books, Authors and Categories, the Publish and Unpublish actions of a book, a dashboard, and the sign-in of the authenticated router), its packages from its lock file, served in production mode. Without it the container only, ready for an app of your own.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts administrator and editor (each its own role, @example.com, the workspace\'s shared password). What the test scenarios log in as.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
ARGEOF
