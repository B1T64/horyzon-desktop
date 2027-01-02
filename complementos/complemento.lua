-- SPDX-License-Identifier: GPL-3.0-only
-- Para escribir una pieza de la barra en Lua, de la 5.1 en adelante. Copiá este archivo al lado del tuyo. Lo que se dicen está en README.md.
local c = {}
local masHondo = 100 -- una lista adentro de otra, y así
local escapes = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

local function utf8(n) -- el número de una letra, en los bytes que ocupa
    if n < 0x80 then return string.char(n) end
    local cola, tope = "", 0x40
    repeat
        cola = string.char(0x80 + n % 0x40) .. cola
        n = math.floor(n / 0x40)
        tope = tope / 2
    until n < tope
    return string.char(0x100 - 2 * tope + n) .. cola
end

-- Un JSON, como tabla. Lo que no se entiende da error.
function c.leer(t)
    local i, hondo = 1, 0
    local valor
    local function sigue(patron)
        local _, fin, que = t:find("^%s*(" .. patron .. ")", i)
        if fin then i = fin + 1 end
        return que
    end
    local function exige(patron) return sigue(patron) or error("JSON que no se entiende, letra " .. i) end
    local function codigo() return tonumber(exige("%x%x%x%x"), 16) end
    local function texto()
        local r = {}
        while true do
            local _, fin, tramo, corta = t:find('^([^"\\]*)(["\\])', i)
            if not fin then error("texto sin cerrar") end
            i = fin + 1
            r[#r + 1] = tramo
            if corta == '"' then return table.concat(r) end
            local e = exige(".")
            if e == "u" then
                local n = codigo()
                local otra = n >= 0xD800 and n < 0xDC00 and tonumber(t:match("^\\u([dD][c-fC-F]%x%x)", i) or "", 16)
                if otra then -- las que no entran en cuatro cifras vienen en dos mitades
                    i = i + 6
                    n = 0x10000 + (n - 0xD800) * 0x400 + otra - 0xDC00
                elseif n >= 0xD800 and n < 0xE000 then n = 0xFFFD -- media letra suelta no es texto
                end
                e = utf8(n)
            end
            r[#r + 1] = escapes[e] or e
        end
    end
    local function varios(cierra, uno)
        local r = {}
        if sigue(cierra) then return r end
        hondo = hondo + 1
        if hondo > masHondo then error("JSON demasiado hondo") end
        repeat uno(r) until not sigue(",")
        hondo = hondo - 1
        exige(cierra)
        return r
    end
    function valor()
        if sigue("{") then
            return varios("}", function(r) exige('"'); local k = texto(); exige(":"); r[k] = valor() end)
        elseif sigue("%[") then return varios("%]", function(r) r[#r + 1] = valor() end)
        elseif sigue('"') then return texto()
        elseif sigue("true") then return true
        elseif sigue("false") then return false
        elseif sigue("null") then return nil
        end
        return tonumber(exige("%-?%d[%d%.eE+-]*"))
    end
    return valor()
end

local function comillas(t)
    return '"' .. tostring(t):gsub('[%c"\\]', function(x) return ("\\u%04x"):format(x:byte()) end) .. '"'
end
-- m.forma: barras, linea, medidor o espectro. m.valores: los números que dibuja, de 0 a 100.
function c.muestra(m)
    local dibujo = m.forma and (',"dibujo":{"forma":%s,"valores":[%s]}'):format(comillas(m.forma), table.concat(m.valores, ",")) or ""
    return ('{"mostrar":{"icono":%s,"texto":%s,"color":%s,"ayuda":%s%s}}'):format(comillas(m.icono or ""), comillas(m.texto or ""), comillas(m.color or "texto"), comillas(m.ayuda or ""), dibujo)
end
function c.decir(t) io.write(t, "\n"); io.flush() end

-- Lo que llega de internet puede ser cualquier cosa: si no se entiende, queda lo que se veía.
local function probar(hacer, ...)
    local bien, que = pcall(hacer, ...)
    if bien then return que end
    io.stderr:write(tostring(que), "\n")
    return '{"listo":true}'
end

-- Atiende hasta que Horyzon la cierra; entre un pedido y otro duerme. Todas devuelven una muestra:
-- p.dato(direccion, texto), p.clic(cual), p.rato() y p.sonido(bandas).
function c.correr(p)
    for renglon in io.lines() do
        local j = c.leer(renglon)
        if j.hola then c.decir('{"hola":1}')
        elseif j.dato == "rato" and p.rato then c.decir(probar(p.rato))
        elseif j.dato == "sonido" and p.sonido then c.decir(probar(p.sonido, j.bandas))
        elseif j.dato == "internet" and p.dato then c.decir(probar(p.dato, j.direccion, j.texto))
        elseif j.clic and p.clic then c.decir(probar(p.clic, j.clic))
        else c.decir('{"listo":true}')
        end
    end
end
return c
