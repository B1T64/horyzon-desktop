#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Una ventana X11 de las viejas: no dice que acepta cerrarse (WM_DELETE_WINDOW), así que cerrarla corta el programa. vieja.py TÍTULO
import ctypes as c
import sys

X = c.CDLL("libX11.so.6")
X.XOpenDisplay.restype = c.c_void_p
X.XDefaultRootWindow.argtypes, X.XDefaultRootWindow.restype = [c.c_void_p], c.c_ulong
X.XCreateSimpleWindow.argtypes = [c.c_void_p, c.c_ulong] + [c.c_int] * 2 + [c.c_uint] * 3 + [c.c_ulong] * 2
X.XCreateSimpleWindow.restype = c.c_ulong
X.XStoreName.argtypes = [c.c_void_p, c.c_ulong, c.c_char_p]
X.XMapWindow.argtypes = [c.c_void_p, c.c_ulong]
X.XNextEvent.argtypes = [c.c_void_p, c.c_void_p]
d = X.XOpenDisplay(None)
w = X.XCreateSimpleWindow(d, X.XDefaultRootWindow(d), 0, 0, 400, 300, 0, 0, 0x446688)
X.XStoreName(d, w, sys.argv[1].encode())
X.XMapWindow(d, w)
evento = c.create_string_buffer(256)
while True:
    X.XNextEvent(d, evento)
