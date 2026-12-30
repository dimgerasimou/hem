// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.bar

BarItem {
    id: item

    BarIcon {
        bar: item.bar
        name: Assistant.asking ? "contact_support" : "forum"
    }
}
