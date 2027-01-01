// SPDX-License-Identifier: GPL-3.0-only
// Lo que suena, dibujado en grande.
import QtQuick
import qs.componentes
import qs.servicios.equipo

Item { implicitWidth: rayas.width; implicitHeight: 90; Rayas { id: rayas; anchors.centerIn: parent; alto: 90; ancho: 12; espejo: true; opacity: Sonido.suena ? 1 : 0.3 } }
