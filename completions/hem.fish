# SPDX-License-Identifier: GPL-3.0-or-later
# hem itself knows what can come next.

complete -c hem -f -a '(hem complete (commandline -opc)[2..] 2>/dev/null)'
