// SPDX-License-Identifier: GPL-3.0-or-later
import qs.common

Label {
    required property var bar
    font.pixelSize: bar.unit(15)
    font.features: ({ "tnum": 1 })
}
