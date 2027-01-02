#!/usr/bin/env lua
-- SPDX-License-Identifier: GPL-3.0-only
-- Cuánta memoria de la PC está ocupada, en un círculo.
local c = require("complemento")
local llena = 85 -- por ciento: desde acá avisa con el color

local function rato()
    local t = {}
    for renglon in io.lines("/proc/meminfo") do
        local que, kb = renglon:match("^(%w+):%s+(%d+)")
        if que then t[que] = tonumber(kb) end
    end
    local usada = t.MemTotal - t.MemAvailable
    local parte = math.floor(usada / t.MemTotal * 100 + 0.5)
    return c.muestra {
        forma = "medidor",
        valores = { parte },
        color = parte >= llena and "alerta" or "acento",
        ayuda = ("%d%%, %.1f de %.1f GB"):format(parte, usada / 1048576, t.MemTotal / 1048576):gsub("%.", ","),
    }
end

c.correr { rato = rato }
