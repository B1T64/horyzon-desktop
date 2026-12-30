// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell.Widgets
import qs

IconImage {
    property string nombre
    source: Motor.icono(nombre)
    asynchronous: true
    mipmap: true
}
