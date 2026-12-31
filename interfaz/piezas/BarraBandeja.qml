// SPDX-License-Identifier: GPL-3.0-only
// Los íconos que ponen los programas (Steam, Discord…).
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.componentes

Row {
    readonly property bool hay: SystemTray.items.values.length > 0
    spacing: 2
    Repeater {
        model: SystemTray.items
        Boton {
            id: bandeja
            required property var modelData
            onTocado: b => {
                if (b === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                else if (b === Qt.MiddleButton) modelData.secondaryActivate();
                else if (modelData.hasMenu) menu.open();
            }
            IconImage { source: bandeja.modelData.icon; implicitSize: 18 }
            QsMenuAnchor { id: menu; menu: bandeja.modelData.menu; anchor { item: bandeja; edges: Edges.Bottom; gravity: Edges.Bottom } }
        }
    }
}
