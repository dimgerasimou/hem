// SPDX-License-Identifier: GPL-3.0-or-later
// All tags with their windows.

import qs.plugins

Plugin {
    commands: ({ overview: () => overview.toggle() })

    Overview { id: overview }
}
