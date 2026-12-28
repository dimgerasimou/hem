// SPDX-License-Identifier: GPL-3.0-or-later

// what is wrong with a file of a plugin, or ""
function mistake(component, folder) {
    return component.status === Component.Ready ? ""
        : component.errorString().trim().split("\n").pop().trim().replace(`file://${folder}/`, "") || "can't be read";
}
