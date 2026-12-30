// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: 2025 Harald Sitter <sitter@kde.org>
// Copia del algoritmo de KRunner (bitap.h y levenshtein.h) sin Qt, solo para comparar velocidad. No va en el programa.
#pragma once
#include <array>
#include <bitset>
#include <limits>
#include <memory>
#include <optional>
#include <string_view>
#include <vector>
namespace krunner {
struct Match { long size, distance; };
inline std::optional<Match> bitap(std::u16string_view name, std::u16string_view pattern, int hd) {
    if (name == pattern) return Match{long(pattern.size()), 0};
    if (pattern.empty() || name.empty()) return {};
    using Mask = std::bitset<64>;
    using PatternMask = std::array<Mask, std::numeric_limits<char16_t>::max()>;
    if (pattern.size() > 63) return {};
    hd = std::min(hd, int(pattern.length() - 1));
    thread_local auto pm = std::make_unique<PatternMask>();
    for (auto c : pattern) pm->at(c).set();
    for (auto c : name) pm->at(c).set();
    for (size_t i = 0; i < pattern.size(); ++i) pm->at(pattern[i]).reset(i);
    Match match{0, long(name.size())};
    std::vector<Mask> bits(hd + 1, Mask().set().reset(0));
    std::vector<Mask> tr(bits.cbegin(), bits.cend());
    for (size_t i = 0; i < name.size(); ++i) {
        auto prev = bits[0];
        const auto mask = pm->at(name[i]);
        bits[0] |= mask;
        bits[0] <<= 1;
        for (int j = 1; j <= hd; ++j) {
            auto bit = bits[j];
            bits[j] = ((bit | mask) << 1) & (prev << 1) & ((tr[j - 1] | (mask << 1)) << 1) & (bits[j - 1] << 1) & prev;
            tr[j - 1] = (prev << 1) | mask;
            prev = bit;
        }
        for (int k = 0; k <= hd; ++k)
            if (0 == (bits[k] & Mask().set(pattern.size()))) {
                const long ns = std::min(i + 1, pattern.size());
                if (k < match.distance && match.size <= ns) match = {ns, k};
            }
    }
    return match.size > 0 ? std::optional(match) : std::nullopt;
}
inline int levenshtein(std::u16string_view name, std::u16string_view q) {
    if (name == q) return 0;
    std::vector<int> a(q.size() + 1, 0), b(q.size() + 1, 0);
    for (size_t i = 0; i <= q.size(); ++i) a[i] = i;
    for (size_t i = 0; i < name.size(); ++i) {
        b[0] = i + 1;
        for (size_t j = 0; j < q.size(); ++j) b[j + 1] = std::min({a[j + 1] + 1, b[j] + 1, name[i] == q[j] ? a[j] : a[j] + 1});
        std::swap(a, b);
    }
    return a[q.size()];
}
}
