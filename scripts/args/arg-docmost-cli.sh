#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Docmost project in this workspace.')
parser.add_argument('-s', '--sql',
                    default="_none_",
                    help='A query on the app\'s database, in its database container (read from stdin, never a command line). Example: --sql "select email, role from users"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project\'s containers (the app, its database, its queue and nginx).')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the app\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the app holds (accounts, groups, spaces, pages, comments, shares, favourites, invitations), to compare test runs.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts administrator (the owner of the workspace; the setup makes it on a new instance) and member again (their names, passwords and roles back).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts from the workspace, all but its owner.')
ARGEOF
