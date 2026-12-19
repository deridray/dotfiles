import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../services"

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    visible: agent.isActive
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: agent.isActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var flow: agent.flow

    PolkitAgent {
        id: agent
        onFlowChanged: {
            response.text = "";
            if (flow) {
                card.enter();
                focusDelay.restart();
            } else card.snap(false);
        }
    }

    Timer {
        id: focusDelay
        interval: 40
        onTriggered: response.forceActiveFocus()
    }

    function cancel(): void {
        response.text = "";
        if (flow) flow.cancelAuthenticationRequest();
    }

    function submit(): void {
        if (!flow || !flow.isResponseRequired) return;
        const answer = response.text;
        response.text = "";
        flow.submit(answer);
    }

    function identityLabels(): var {
        const labels = [];
        const identities = flow?.identities;
        if (identities) for (let i = 0; i < identities.length; i++) labels.push(String(identities[i]));
        return labels;
    }

    function selectedIdentityIndex(): int {
        const identities = flow?.identities;
        if (identities) for (let i = 0; i < identities.length; i++)
            if (identities[i] === flow.selectedIdentity) return i;
        return 0;
    }

    MouseArea { anchors.fill: parent; onClicked: root.cancel() }

    PanelCard {
        id: card
        section: "settings"
        islandId: "polkit"
        keepBar: Theme.keepBarFor(islandId)
        output: root.screen
        x: island ? islandX : Math.round((parent.width - width) / 2)
        y: island ? islandY : Math.round((parent.height - height) / 2)
        width: Math.min(root.width - 32, 400)
        implicitHeight: contents.implicitHeight + 24
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: contents
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 8

            RowLayout {
                id: authHeader
                visible: Theme.headerVisible("polkit")
                Layout.fillWidth: true
                DashMono { text: "󰌾  Authentication"; color: Theme.primary; font.bold: true; Layout.fillWidth: true }
                DashCommand { text: "cancel"; onTriggered: root.cancel() }
            }
            DashRule { visible: authHeader.visible }
            DashMono {
                Layout.fillWidth: true
                text: root.flow?.message || "Authentication required"
                wrapMode: Text.WordWrap
                color: Theme.textOnSurface
            }
            ChoiceStrip {
                Layout.fillWidth: true
                visible: (root.flow?.identities?.length || 0) > 1
                choices: root.identityLabels()
                selected: root.selectedIdentityIndex()
                onPicked: index => { if (root.flow) root.flow.selectedIdentity = root.flow.identities[index]; }
            }
            DashMono {
                Layout.fillWidth: true
                visible: !!root.flow?.supplementaryMessage
                text: root.flow?.supplementaryMessage || ""
                wrapMode: Text.WordWrap
                color: root.flow?.supplementaryIsError ? Theme.error : Theme.textOnSurfaceVariant
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !!root.flow?.isResponseRequired
                spacing: 8
                DashMono { text: root.flow?.inputPrompt || "Password:"; color: Theme.primary }
                TextInput {
                    id: response
                    Layout.fillWidth: true
                    color: Theme.textOnSurface
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSizeFor("settings")
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    clip: true
                    onAccepted: root.submit()
                    Keys.onEscapePressed: root.cancel()
                }
            }
        }
    }
}
