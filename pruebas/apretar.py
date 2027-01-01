# SPDX-License-Identifier: GPL-3.0-only
# Espera a que aparezca el archivo y después pide más memoria de la que le dan, sin parar. Corre en un grupo con tope.
import os, sys, time
while not os.path.exists(sys.argv[1]): time.sleep(.1)
while True:
    b = bytearray()
    for _ in range(40): b += b'x' * (2 << 20); time.sleep(.01)
