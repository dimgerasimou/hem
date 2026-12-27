// SPDX-License-Identifier: GPL-3.0-or-later
// How sizes on the bar follow.

import qs.common

Spring {
    required property var bar
    still: bar.still
    stiffness: bar.fluid ? 380 : 700
    damping: bar.fluid ? 0.75 : 1
}
