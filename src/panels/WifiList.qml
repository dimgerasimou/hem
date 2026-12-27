// SPDX-License-Identifier: GPL-3.0-or-later
// The Wi-Fi networks nearby. A click connects or disconnects; a new network
// asks for its password.

import QtQuick
import Quickshell
import Quickshell.Networking as Nm
import qs.common
import qs.services

PanelList {
    id: list

    property bool open: false
    property Nm.WifiNetwork asking: null       // the one whose password is needed
    property Nm.WifiNetwork failed: null
    onOpenChanged: {
        asking = null;
        failed = null;
    }

    title: "Wi-Fi"
    empty: Network.wifiOn ? "Looking for networks..." : "Wi-Fi is off"
    count: networks.count

    Binding {
        target: Network.wifi
        property: "scannerEnabled"
        value: list.open
        when: Network.wifi !== null
    }

    function needsPassword(network) {
        return [Nm.WifiSecurityType.WpaPsk, Nm.WifiSecurityType.Wpa2Psk, Nm.WifiSecurityType.Sae].includes(network.security);
    }

    // strong ones first, in steps, so they don't keep changing places
    function rank(network) {
        return (network.connected ? 100 : 0) + (network.known ? 10 : 0) + Math.round(network.signalStrength * 3);
    }

    Repeater {
        id: networks
        model: ScriptModel {
            values: !Network.wifiOn ? [] : Network.networks.filter(n => n.name !== "")
                .sort((a, b) => list.rank(b) - list.rank(a) || a.name.localeCompare(b.name))
        }
        Column {
            id: row
            required property Nm.WifiNetwork modelData
            readonly property bool asked: list.asking === modelData
            width: list.across

            Connections {
                target: row.modelData
                function onConnectionFailed(reason) {
                    list.failed = row.modelData;
                    if (reason === Nm.ConnectionFailReason.NoSecrets && list.needsPassword(row.modelData))
                        list.asking = row.modelData;
                }
            }

            PanelList.Entry {
                icon: Icons.wifi(row.modelData.signalStrength)
                title: row.modelData.name
                chosen: row.modelData.connected
                note: row.modelData.state === Nm.ConnectionState.Connecting ? "Connecting..."
                    : list.failed === row.modelData ? (row.asked ? "Wrong password" : "Couldn't connect")
                    : row.modelData.connected ? "" : row.modelData.known ? "Known"
                    : list.needsPassword(row.modelData) && !row.asked ? "Password" : ""
                onClicked: {
                    list.failed = null;
                    if (row.modelData.connected)
                        row.modelData.disconnect();
                    else if (row.modelData.known || !list.needsPassword(row.modelData))
                        row.modelData.connect();
                    else
                        list.asking = row.asked ? null : row.modelData;
                }
            }
            Loader {
                active: row.asked
                visible: active
                width: parent.width
                sourceComponent: PanelField {
                    hint: "Password"
                    secret: true
                    onAccepted: text => {
                        list.failed = null;
                        list.asking = null;
                        row.modelData.connectWithPsk(text);
                    }
                    onCancelled: list.asking = null
                }
            }
        }
    }
}
