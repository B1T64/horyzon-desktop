// SPDX-License-Identifier: GPL-3.0-only
// IDEA de Vitals y Resources. Propio: habla directo con el núcleo y con NVML, sin abrir nvidia-smi.
#include "sistema.hpp"
#include <dlfcn.h>
#include <filesystem>
#include <fstream>

namespace tero {
Sistema::Sistema() {
    std::error_code e;
    for (const auto &d : std::filesystem::directory_iterator("/sys/class/hwmon", e)) {
        std::string n; std::ifstream(d.path() / "name") >> n;
        if (n == "k10temp" || n == "coretemp" || n == "zenpower") sensor_ = d.path() / "temp1_input";
    }
    if ((nvml_ = dlopen("libnvidia-ml.so.1", RTLD_LAZY))) {
        const auto iniciar = reinterpret_cast<int (*)()>(dlsym(nvml_, "nvmlInit_v2"));
        const auto placa = reinterpret_cast<int (*)(unsigned, void **)>(dlsym(nvml_, "nvmlDeviceGetHandleByIndex_v2"));
        temperatura_ = reinterpret_cast<decltype(temperatura_)>(dlsym(nvml_, "nvmlDeviceGetTemperature"));
        uso_ = reinterpret_cast<decltype(uso_)>(dlsym(nvml_, "nvmlDeviceGetUtilizationRates"));
        if (!iniciar || !placa || iniciar() || placa(0, &placa_)) placa_ = nullptr;
    }
    medir();
}
Sistema::~Sistema() {
    if (!nvml_) return;
    if (const auto f = reinterpret_cast<int (*)()>(dlsym(nvml_, "nvmlShutdown"))) f();
    dlclose(nvml_);
}

nlohmann::json Sistema::medir() {
    nlohmann::json r{{"tipo", "sistema"}};
    std::string p; unsigned long long v[8]{}, t = 0;
    if (std::ifstream f("/proc/stat"); f >> p) for (auto &x : v) { f >> x; t += x; }
    const auto l = v[3] + v[4];
    r["cpu"] = t > total_ ? double((t - total_) - (l - libre_)) / double(t - total_) : 0.;
    total_ = t; libre_ = l;
    double todo = 1, queda = 0; std::ifstream m("/proc/meminfo");
    for (std::string k, u; m >> k;) { double x; m >> x; std::getline(m, u); if (k == "MemTotal:") todo = x; if (k == "MemAvailable:") { queda = x; break; } }
    r["memoria"] = 1 - queda / todo; r["memoriaGB"] = (todo - queda) / 1048576;
    double c = 0; if (!sensor_.empty() && std::ifstream(sensor_) >> c) r["temp"] = c / 1000;
    unsigned g = 0, u[2]{};
    if (placa_ && temperatura_ && !temperatura_(placa_, 0, &g)) r["tempPlaca"] = g;
    if (placa_ && uso_ && !uso_(placa_, u)) r["placa"] = u[0] / 100.;
    return r;
}
}
