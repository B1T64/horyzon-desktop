// SPDX-License-Identifier: GPL-3.0-only
// Qué versión es este programa. La anota construir.sh al lado, en bin/version: así cambiar de versión no obliga a compilar de nuevo.
#pragma once
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <string>

namespace horyzon {
inline int version() {
    std::error_code e;
    std::ifstream f(std::filesystem::read_symlink("/proc/self/exe", e).parent_path() / "version");
    std::string v;
    if (!std::getline(f, v)) v = "sin número";
    std::printf("Horyzon %s\n", v.c_str());
    return 0;
}
}
