// SPDX-License-Identifier: GPL-3.0-or-later
import qs.config
import qs.services

BarItem {
    id: item

    readonly property string language: Config.nameOf(Compositor.language)
    readonly property int letters: options.letters
    shown: language !== ""

    BarText {
        bar: item.bar
        text: item.letters === 0 ? item.language : item.language.slice(0, item.letters).toUpperCase()
        font.pixelSize: item.bar.unit(14)
    }
}
