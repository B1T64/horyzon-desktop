#!/usr/bin/env lua
-- SPDX-License-Identifier: GPL-3.0-only
-- El euro en la barra. Un clic cambia entre venta y compra.
local c = require("complemento")
local compra, venta, veCompra

local function pesos(n) -- 1500 -> $1.500
    local t = ("%.0f"):format(n):reverse():gsub("%d%d%d", "%0."):reverse():gsub("^%.", "")
    return "$" .. t
end

local function mostrar()
    if not venta then return c.muestra { icono = "money-symbolic", texto = "—", color = "tenue", ayuda = "sin datos todavía" } end
    return c.muestra {
        icono = "money-symbolic",
        texto = "€ " .. pesos(veCompra and compra or venta),
        ayuda = "compra " .. pesos(compra) .. ", venta " .. pesos(venta),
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
