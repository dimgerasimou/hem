// SPDX-License-Identifier: GPL-3.0-or-later
// How the rest of the menu moves along with the highlight.

import qs.common

Spring {
    required property var menu
    still: menu.still
    stiffness: menu.fluid ? 380 : 700
    damping: menu.fluid ? 0.7 : 1
}
