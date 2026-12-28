// SPDX-License-Identifier: GPL-3.0-or-later
// Asks for your password when a program needs more rights.

import qs.plugins

Plugin {
    problem: agent.problem

    PasswordAgent { id: agent }
}
