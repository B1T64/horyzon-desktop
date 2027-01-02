#!/usr/bin/env lua
-- SPDX-License-Identifier: GPL-3.0-only
-- El euro en la barra. Un clic cambia entre venta y compra.
local c = require("complemento")
local compra, venta, veCompra

local function mostrar()
    if not venta then return c.muestra { icono = "money-symbolic", texto = "—", color = "tenue", ayuda = "sin datos todavía" } end
    return c.muestra {
        icono = "money-symbolic",
        texto = ("€ $%.0f"):format(veCompra and compra or venta),
        ayuda = ("compra $%.0f, venta $%.0f"):format(compra, venta),
    }
end

c.correr {
    dato = function(_, texto)
        local j = c.leer(texto)
        compra, venta = j.compra, j.venta
        return mostrar()
    end,
    clic = function()
        veCompra = not veCompra
        return mostrar()
    end,
}
