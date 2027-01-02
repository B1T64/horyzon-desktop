// SPDX-License-Identifier: GPL-3.0-only
#include "equipo/hora.hpp"
#include <cerrno>
#include <cstdint>
#include <ctime>
#include <limits>
#include <sys/timerfd.h>
#include <unistd.h>

namespace horyzon {
SaltoDeHora::SaltoDeHora() : fd_(timerfd_create(CLOCK_REALTIME, TFD_CLOEXEC | TFD_NONBLOCK)) { armar(); }
SaltoDeHora::~SaltoDeHora() { if (fd_ >= 0) close(fd_); }

void SaltoDeHora::armar() {
    itimerspec nunca{};
    nunca.it_value.tv_sec = std::numeric_limits<time_t>::max();
    if (fd_ >= 0 && timerfd_settime(fd_, TFD_TIMER_ABSTIME | TFD_TIMER_CANCEL_ON_SET, &nunca, nullptr) < 0) { close(fd_); fd_ = -1; }
}

bool SaltoDeHora::atender() {
    std::uint64_t veces = 0;
    const bool salto = read(fd_, &veces, sizeof veces) < 0 && errno == ECANCELED;
    armar();
    return salto;
}
}
