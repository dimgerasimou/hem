// SPDX-License-Identifier: GPL-3.0-or-later
// Whether a program sees the screen, from PipeWire. It gets it through the desktop
// portal, which makes a node for it; one that records without the portal isn't here.
pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    readonly property bool on: screens.length > 0
    // a camera is also a source of video
    readonly property var screens: Pipewire.nodes.values.filter(n =>
        n.type === PwNodeType.VideoSource && !/^(v4l2|libcamera)/.test(n.name))
}
