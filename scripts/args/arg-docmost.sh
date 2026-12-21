#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the test content of the step pack: the space Handbook with the pages Getting started (with Install under it) and Release notes, the group Everyone as its writers (and the workspace, owned by administrator, when there is none). Without it the app has no space but General.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the workspace and the default accounts administrator (its owner) and member, with the workspace\'s shared password; each signs in with its email address (administrator@example.com, member@example.com). What the test scenarios log in as. Without it (and without --install) the app shows its setup form.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
ARGEOF
