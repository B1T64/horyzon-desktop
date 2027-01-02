// SPDX-License-Identifier: GPL-3.0-only
#pragma once

namespace horyzon {
// Avisa cuando la hora salta: la PC se despertó, o internet corrigió el reloj. No mira cada rato: el núcleo cancela un temporizador que nunca vence.
// IDEA de systemd (time_change_fd). Un reloj que espera "hasta el próximo minuto" no cuenta lo dormido: al despertar mostraba la hora de anoche.
class SaltoDeHora {
public:
    SaltoDeHora();
    SaltoDeHora(const SaltoDeHora &) = delete;
    SaltoDeHora &operator=(const SaltoDeHora &) = delete;
    ~SaltoDeHora();
    int fd() const { return fd_; }
    bool atender(); // true: saltó
private:
    void armar();
    int fd_;
};
}
