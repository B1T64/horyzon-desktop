// SPDX-License-Identifier: GPL-3.0-only
// IDEA de KRunner (runners/calculator, KDE): responder mientras se escribe, coma decimal y "x" como multiplicar.
// El motor es propio. KRunner usa libqalculate, que sabe mucho más (símbolos, monedas) pero carga una biblioteca grande.
#include "buscar/calculo.hpp"
#include "base/texto.hpp"
#include <array>
#include <charconv>
#include <cmath>
#include <format>
#include <numbers>
#include <vector>

namespace horyzon {
namespace {
struct Error {};
constexpr size_t largoMaximo = 300;     // nadie escribe una cuenta más larga en el buscador
constexpr int hondoMaximo = 200;        // paréntesis y signos uno adentro de otro: cada uno es una llamada más
constexpr double factorialMaximo = 170; // el de 171 no entra en un double
constexpr double casiCero = 1e-12;      // lo que sobra por redondeo: sen(180) no da 0 justo
constexpr size_t cifrasPorGrupo = 3, cifrasJuntas = 4; // 12 345 va separado; 1234 no
bool esCifra(char c) { return std::isdigit(static_cast<unsigned char>(c)); }

class Lector {
public:
    explicit Lector(std::string s) : s_(std::move(s)) {}
    double todo() {
        const double v = suma();
        if (i_ != s_.size()) throw Error{};
        return v;
    }
    bool huboOperacion = false;

private:
    void espacios() { while (i_ < s_.size() && s_[i_] == ' ') ++i_; }
    bool come(std::string_view c) {
        espacios();
        if (!std::string_view(s_).substr(i_).starts_with(c)) return false;
        i_ += c.size();
        espacios();
        return true;
    }
    struct Hondo {
        int &n;
        explicit Hondo(int &x) : n(x) { if (++n > hondoMaximo) { --n; throw Error{}; } }
        ~Hondo() { --n; }
    };
    double suma() {
        Hondo h(nivel_);
        double v = producto();
        for (;;) {
            const bool mas = come("+");
            if (!mas && !come("-")) return v;
            huboOperacion = true;
            ultimoPorciento_ = false;
            double d = producto();
            if (ultimoPorciento_) d *= v; // 200 + 10% = 220
            v += mas ? d : -d;
            ultimoPorciento_ = false;
        }
    }
    double producto() {
        double v = signo();
        for (;;) {
            if (come("*") || come("de ")) v *= signo();
            else if (come("/")) { const double d = signo(); if (d == 0) throw Error{}; v /= d; }
            else if (come("mod ")) { const double d = signo(); if (d == 0) throw Error{}; v = std::fmod(v, d); }
            else if (espacios(), i_ < s_.size() && (s_[i_] == '(' || (s_[i_] >= 'a' && s_[i_] <= 'z'))) v *= potencia(); // 2(3), 2pi
            else return v;
            huboOperacion = true;
            ultimoPorciento_ = false;
        }
    }
    double signo() {
        Hondo h(nivel_);
        if (come("-")) return -signo();
        if (come("+")) return signo();
        return potencia();
    }
    double potencia() {
        double v = atomo();
        for (;;) {
            if (come("%")) { v /= 100; ultimoPorciento_ = true; huboOperacion = true; }
            else if (come("!")) {
                if (v < 0 || v != std::floor(v) || v > factorialMaximo) throw Error{};
                v = std::round(std::tgamma(v + 1)); huboOperacion = true;
            } else break;
        }
        if (come("^")) { huboOperacion = true; v = std::pow(v, signo()); }
        return v;
    }
    double entreParentesis() { // ya se leyó el "("
        const double v = suma();
        if (!come(")")) throw Error{};
        ultimoPorciento_ = false;
        return v;
    }
    double numero() {
        const char *a = s_.data() + i_, *f = s_.data() + s_.size();
        const auto leido = [&](auto n, auto r) { if (r.ec != std::errc{}) throw Error{}; i_ = r.ptr - s_.data(); return double(n); };
        if (f - a > 2 && a[0] == '0' && (a[1] == 'x' || a[1] == 'b')) {
            unsigned long long n = 0;
            const auto r = std::from_chars(a + 2, f, n, a[1] == 'x' ? 16 : 2);
            huboOperacion = true;
            return leido(n, r);
        }
        double v = 0;
        const auto r = std::from_chars(a, f, v);
        return leido(v, r);
    }
    double conNombre() { // pi, e, o una función con su paréntesis
        size_t j = i_;
        while (j < s_.size() && s_[j] >= 'a' && s_[j] <= 'z') ++j;
        const std::string n = s_.substr(i_, j - i_);
        if (n.empty()) throw Error{};
        i_ = j;
        huboOperacion = true;
        if (n == "pi") return std::numbers::pi;
        if (n == "e") return std::numbers::e;
        static constexpr double grado = std::numbers::pi / 180;
        const std::array<std::pair<std::string_view, double (*)(double)>, 13> f{{
            {"raiz", [](double x) { return std::sqrt(x); }}, {"sqrt", [](double x) { return std::sqrt(x); }},
            {"abs", [](double x) { return std::abs(x); }}, {"ln", [](double x) { return std::log(x); }},
            {"log", [](double x) { return std::log10(x); }},
            {"exp", [](double x) { return std::exp(x); }}, {"sen", [](double x) { return std::sin(x * grado); }},
            {"sin", [](double x) { return std::sin(x * grado); }}, {"cos", [](double x) { return std::cos(x * grado); }},
            {"tan", [](double x) { return std::tan(x * grado); }}, {"redondear", [](double x) { return std::round(x); }},
            {"piso", [](double x) { return std::floor(x); }}, {"techo", [](double x) { return std::ceil(x); }}}};
        for (const auto &[k, fn] : f) if (k == n) { if (!come("(")) throw Error{}; return fn(entreParentesis()); }
        throw Error{};
    }
    double atomo() {
        espacios();
        if (come("(")) return entreParentesis();
        return i_ < s_.size() && (esCifra(s_[i_]) || s_[i_] == '.') ? numero() : conNombre();
    }
    std::string s_;
    size_t i_ = 0;
    int nivel_ = 0;
    bool ultimoPorciento_ = false;
};

struct Unidad { std::string_view nombres; char tipo; double factor; std::string_view muestra; };
constexpr double celsius = 1, fahrenheit = 2, kelvin = 3; // las temperaturas no se pasan con un factor: ahí va cuál es
// Factor a la unidad base de cada tipo. Los nombres van separados por espacios.
constexpr Unidad unidades[] = {
    {"mm milimetro milimetros", 'l', .001, "mm"}, {"cm centimetro centimetros", 'l', .01, "cm"}, {"m metro metros", 'l', 1, "m"},
    {"km kilometro kilometros", 'l', 1000, "km"}, {"in pulgada pulgadas inch", 'l', .0254, "pulgadas"}, {"ft pie pies feet", 'l', .3048, "pies"},
    {"yd yarda yardas", 'l', .9144, "yardas"}, {"mi milla millas miles", 'l', 1609.344, "millas"}, {"stud studs", 'l', .28, "studs"},
    {"mg miligramo miligramos", 'p', 1e-6, "mg"}, {"g gramo gramos", 'p', .001, "g"}, {"kg kilo kilos kilogramo kilogramos", 'p', 1, "kg"},
    {"t tonelada toneladas", 'p', 1000, "t"}, {"oz onza onzas", 'p', .028349523125, "onzas"}, {"lb lbs libra libras", 'p', .45359237, "libras"},
    {"ms milisegundo milisegundos", 't', .001, "ms"}, {"s seg segundo segundos", 't', 1, "s"}, {"min minuto minutos", 't', 60, "min"},
    {"h hs hora horas", 't', 3600, "h"}, {"dia dias", 't', 86400, "días"}, {"semana semanas", 't', 604800, "semanas"},
    {"bit bits", 'd', .125, "bits"}, {"b byte bytes", 'd', 1, "bytes"}, {"kb", 'd', 1e3, "KB"}, {"mb", 'd', 1e6, "MB"}, {"gb", 'd', 1e9, "GB"},
    {"tb", 'd', 1e12, "TB"}, {"kib", 'd', 1024, "KiB"}, {"mib", 'd', 1048576, "MiB"}, {"gib", 'd', 1073741824, "GiB"},
    {"ml mililitro mililitros", 'v', .001, "ml"}, {"l litro litros", 'v', 1, "l"}, {"gal galon galones", 'v', 3.785411784, "galones"},
    {"km/h kmh kph", 'k', 1 / 3.6, "km/h"}, {"m/s", 'k', 1, "m/s"}, {"mph", 'k', .44704, "mph"},
    {"c celsius", 'g', celsius, "°C"}, {"f fahrenheit", 'g', fahrenheit, "°F"}, {"k kelvin", 'g', kelvin, "K"}};

const Unidad *unidad(std::string_view n) {
    for (const auto &u : unidades)
        for (size_t i = 0; i < u.nombres.size();) {
            const size_t f = std::min(u.nombres.find(' ', i), u.nombres.size());
            if (u.nombres.substr(i, f - i) == n) return &u;
            i = f + 1;
        }
    return nullptr;
}

double grados(double v, double de, double a) {
    constexpr double hielo = 32, porGrado = 1.8, ceroAbsoluto = 273.15; // el agua se congela a 32 °F; cada °C son 1,8 °F; 0 K son -273,15 °C
    const double c = de == celsius ? v : de == fahrenheit ? (v - hielo) / porGrado : v - ceroAbsoluto;
    return a == celsius ? c : a == fahrenheit ? c * porGrado + hielo : c + ceroAbsoluto;
}

std::string mostrar(double v) {
    if (!std::isfinite(v)) throw Error{};
    if (std::abs(v) < casiCero) v = 0;
    std::string s = std::format("{:.12g}", v);
    const size_t coma = s.find('.');
    if (coma != std::string::npos) s[coma] = ',';
    if (s.find('e') == std::string::npos) { // separa miles con espacio fino a partir de 5 cifras
        size_t fin = coma == std::string::npos ? s.size() : coma;
        const size_t ini = s[0] == '-';
        if (fin - ini > cifrasJuntas) for (size_t k = fin; k > ini + cifrasPorGrupo;) s.insert(k -= cifrasPorGrupo, "\u202F");
    }
    return s;
}

// "1.234,5" y "1,5" son 1234.5 y 1.5; "1.5" queda igual.
void numeros(std::string &s) {
    if (s.find(',') == std::string::npos) return;
    std::string r;
    for (size_t i = 0; i < s.size(); ++i) {
        if (s[i] == '.') {
            size_t j = i + 1;
            while (j < s.size() && esCifra(s[j])) ++j;
            if (j - i == 1 + cifrasPorGrupo && j < s.size() && (s[j] == ',' || s[j] == '.')) continue;
        }
        r += s[i] == ',' ? '.' : s[i];
    }
    s = std::move(r);
}
void cambiar(std::string &s, std::string_view a, std::string_view b) {
    for (size_t i = 0; (i = s.find(a, i)) != std::string::npos; i += b.size()) s.replace(i, a.size(), b);
}
void sinFinal(std::string &s, std::string_view sobran) { while (!s.empty() && sobran.contains(s.back())) s.pop_back(); }

std::string limpiar(std::string_view texto) { // como lo escribe una persona -> como lo entiende Lector
    std::string s(texto);
    cambiar(s, "×", "*"); cambiar(s, "÷", "/"); cambiar(s, "√", "raiz"); cambiar(s, "π", "pi"); cambiar(s, "°", "");
    s = normalizar(s);
    sinFinal(s, " =");
    s.erase(0, std::min(s.find_first_not_of(" ="), s.size()));
    numeros(s);
    return s;
}

// ¿La x de ese lugar multiplica? "3x4" y "3 x (4)" sí; "0xff" y "max" no.
bool esPor(const std::string &s, size_t i) {
    size_t a = i, b = i + 1; // lo que hay de cada lado, sin contar espacios
    while (a && s[a - 1] == ' ') --a;
    while (b < s.size() && s[b] == ' ') ++b;
    if (!a || b == s.size()) return false;
    const bool hexadecimal = s[a - 1] == '0' && a == i && b == i + 1 && (a == 1 || !esCifra(s[a - 2]));
    return (esCifra(s[a - 1]) || s[a - 1] == ')') && (esCifra(s[b]) || s[b] == '(') && !hexadecimal;
}

// "10 km a millas": la cuenta de la izquierda puede ser cualquiera.
std::optional<Cuenta> convertir(const std::string &s) {
    for (const std::string_view sep : {" a ", " en ", " to ", " in "}) {
        const size_t p = s.rfind(sep);
        if (p == std::string::npos) continue;
        std::string izq = s.substr(0, p);
        sinFinal(izq, " ");
        size_t u = izq.size();
        while (u && ((izq[u - 1] >= 'a' && izq[u - 1] <= 'z') || izq[u - 1] == '/')) --u;
        const Unidad *a = unidad(std::string_view(izq).substr(u)), *b = unidad(std::string_view(s).substr(p + sep.size()));
        if (!a || !b || a->tipo != b->tipo || !u) continue;
        izq.resize(u);
        sinFinal(izq, " ");
        const double v = Lector(izq).todo();
        const double r = a->tipo == 'g' ? grados(v, a->factor, b->factor) : v * a->factor / b->factor;
        return Cuenta{mostrar(r) + " " + std::string(b->muestra), mostrar(v) + " " + std::string(a->muestra)};
    }
    return {};
}
}

std::optional<Cuenta> calcular(std::string_view texto) {
    if (texto.size() < 2 || texto.size() > largoMaximo) return {};
    std::string s = limpiar(texto);
    if (s.empty()) return {};
    for (size_t i = 1; i + 1 < s.size(); ++i) if (s[i] == 'x' && esPor(s, i)) s[i] = '*';
    try {
        if (auto r = convertir(s)) return r;
        Lector l(s);
        const double v = l.todo();
        if (!l.huboOperacion) return {};
        if (s == "e" || s == "pi" || s.find_first_of("0123456789") != std::string::npos) return Cuenta{mostrar(v), std::string(texto)};
    } catch (const Error &) {}
    return {};
}
}
