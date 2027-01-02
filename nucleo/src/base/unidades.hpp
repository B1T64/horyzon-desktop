// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <cstddef>

namespace horyzon {
// De bytes a KB y a MB. El núcleo de Linux da la memoria en KB: ahí kibi pasa a MB y mebi a GB.
constexpr std::size_t kibi = 1024, mebi = kibi * kibi;
}
