// SPDX-License-Identifier: GPL-3.0-only
#include "complementos/proceso.hpp"
#include "base/unidades.hpp"
#include <csignal>
#include <fcntl.h>
#include <sys/syscall.h>
#include <unistd.h>

namespace horyzon {
namespace {
constexpr int cano = 512 * kibi; // que entre entero lo que se baja de internet, con sus barras de escape
}

Proceso::Proceso(const std::vector<std::string> &orden) {
    std::vector<char *> a; // antes de fork: después no se puede pedir memoria
    a.reserve(orden.size() + 1);
    for (const auto &x : orden) a.push_back(const_cast<char *>(x.c_str()));
    a.push_back(nullptr);
    int va[2], viene[2];
    if (pipe2(va, O_CLOEXEC)) return;
    if (pipe2(viene, O_CLOEXEC)) { close(va[0]); close(va[1]); return; }
    const pid_t pid = fork();
    if (pid == 0) {
        dup2(va[0], STDIN_FILENO);
        dup2(viene[1], STDOUT_FILENO);
        if (const int nada = open("/dev/null", O_WRONLY); nada >= 0) dup2(nada, STDERR_FILENO);
        close_range(STDERR_FILENO + 1, ~0U, 0);
        std::signal(SIGPIPE, SIG_DFL);
        std::signal(SIGCHLD, SIG_DFL); // el motor los ignora, y eso se hereda
        execvp(a[0], a.data());
        _exit(1);
    }
    close(va[0]);
    close(viene[1]);
    if (pid < 0) { close(va[1]); close(viene[0]); return; }
    quien_ = int(syscall(SYS_pidfd_open, pid, 0));
    entrada_ = va[1];
    salida_ = viene[0];
    fcntl(entrada_, F_SETPIPE_SZ, cano);
    for (const int f : {entrada_, salida_}) fcntl(f, F_SETFL, O_NONBLOCK);
}
Proceso::~Proceso() {
    if (quien_ >= 0) syscall(SYS_pidfd_send_signal, quien_, SIGKILL, nullptr, 0);
    for (const int f : {quien_, entrada_, salida_}) if (f >= 0) close(f);
}
bool Proceso::decir(std::string_view t) const { return write(entrada_, t.data(), t.size()) == ssize_t(t.size()); }
}
