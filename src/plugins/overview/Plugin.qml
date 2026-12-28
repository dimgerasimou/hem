// SPDX-License-Identifier: GPL-3.0-or-later
// All tags with their windows.

import qs.plugins
import qs.services

Plugin {
    commands: ({ 
        overview: () => Object.keys(Compositor.desks).length > 0 ? overview.toggle() : "hem doesn't know the tags of this compositor"
     })

    Overview { id: overview }
}
