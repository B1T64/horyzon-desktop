// SPDX-License-Identifier: GPL-3.0-only
// El fondo de Horyzon: un horizonte de mar calculado con la física de la luz en el aire, sin fotos ni dibujos de nadie.
//   horizonte ANCHO ALTO SOL SALIDA.ppm [muestras]     SOL: grados sobre el horizonte (-4 = recién se fue)
// El color del cielo sale de cómo dispersan la luz el aire, el polvo y el ozono (Nishita 1993; Hillaire 2020 para el ozono).
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <numbers>
#include <thread>
#include <utility>
#include <vector>

namespace {
constexpr double pi = std::numbers::pi;
struct V {
    double x = 0, y = 0, z = 0;
    V operator+(V o) const { return {x + o.x, y + o.y, z + o.z}; }
    V operator-(V o) const { return {x - o.x, y - o.y, z - o.z}; }
    V operator*(V o) const { return {x * o.x, y * o.y, z * o.z}; }
    V operator*(double k) const { return {x * k, y * k, z * k}; }
    V &operator+=(V o) { return *this = *this + o; }
};
double punto(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
double largo(V a) { return std::sqrt(punto(a, a)); }
V unidad(V a) { return a * (1 / largo(a)); }
V expo(V a) { return {std::exp(a.x), std::exp(a.y), std::exp(a.z)}; }
V mezcla(V a, V b, double k) { return a * (1 - k) + b * k; }
double suave(double a, double b, double x) { x = std::clamp((x - a) / (b - a), 0., 1.); return x * x * (3 - 2 * x); }

// ---- Ruido
struct Azar { // xorshift: uno por fila, así sale igual con cualquier cantidad de hilos
    uint64_t s;
    explicit Azar(uint64_t n) : s(n * 0x9E3779B97F4A7C15ull + 0x1234567) { for (int i = 0; i < 4; ++i) (*this)(); }
    double operator()() { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return double(s >> 11) * 0x1p-53; }
};
double dado(int x, int y, uint32_t semilla = 0) {
    uint32_t h = uint32_t(x) * 374761393u + uint32_t(y) * 668265263u + semilla * 2246822519u;
    h = (h ^ (h >> 13)) * 1274126177u; h = (h ^ (h >> 16)) * 2654435769u;
    return double(h ^ (h >> 15)) / 4294967296.;
}
double ruido(double x, double y, uint32_t semilla) {
    const double fx = std::floor(x), fy = std::floor(y), a = x - fx, b = y - fy, u = a * a * a * (a * (a * 6 - 15) + 10), v = b * b * b * (b * (b * 6 - 15) + 10);
    const int i = int(fx), j = int(fy);
    const auto g = [&](int p, int q) { const double t = dado(i + p, j + q, semilla) * 2 * pi; return std::cos(t) * (a - p) + std::sin(t) * (b - q); };
    return std::lerp(std::lerp(g(0, 0), g(1, 0), u), std::lerp(g(0, 1), g(1, 1), u), v) * 1.4;
}
double nube(double x, double y, int octavas, uint32_t semilla) {
    double r = 0, k = .5;
    for (int i = 0; i < octavas; ++i) { r += k * ruido(x, y, semilla + uint32_t(i)); const double t = x * .8 - y * .6; y = (x * .6 + y * .8) * 2.03; x = t * 2.03; k *= .5; }
    return r;
}

// ---- El aire (kilómetros)
constexpr double tierra = 6360, techo = 6460;
const V rayleigh{5.802e-3, 13.558e-3, 33.1e-3}, ozono{.650e-3, 1.881e-3, .085e-3};
constexpr double polvo = 3.0e-3, polvoCorta = 3.4e-3;
double corte(V o, V d, double r) { const double b = punto(o, d), c = punto(o, o) - r * r, q = b * b - c; return q < 0 ? -1 : -b + std::sqrt(q); }
bool tapa(V o, V d) { const double b = punto(o, d), q = b * b - punto(o, o) + tierra * tierra; return b < 0 && q > 0; }
struct Aire { double r, m, o; };
Aire aire(V p) { const double h = std::max(0., largo(p) - tierra); return {std::exp(-h / 8), std::exp(-h / 1.2), std::max(0., 1 - std::abs(h - 25) / 15)}; }
V pierde(Aire a) { return (rayleigh * a.r + V{1, 1, 1} * ((polvo + polvoCorta * .1) * a.m) + ozono * a.o) * -1; }
V llega(V p, V sol) { // cuánta luz del sol llega a ese punto
    if (tapa(p, sol)) return {};
    const double t = corte(p, sol, techo), dt = t / 40;
    V s;
    for (int i = 0; i < 40; ++i) s += pierde(aire(p + sol * ((i + .5) * dt))) * dt;
    return expo(s);
}
V cielo(V d, V sol) {
    const V o{0, tierra + .02, 0};
    d.y = std::max(d.y, 5e-4); d = unidad(d);
    const double t = corte(o, d, techo), mu = punto(d, sol), g = .78;
    const double fr = 3 / (16 * pi) * (1 + mu * mu), fm = 3 / (8 * pi) * (1 - g * g) * (1 + mu * mu) / ((2 + g * g) * std::pow(1 + g * g - 2 * g * mu, 1.5));
    V suma, camino;
    constexpr int n = 160;
    double antes = 0;
    for (int i = 0; i < n; ++i) {
        const double hasta = t * std::pow((i + 1.) / n, 1.8), dt = hasta - antes;
        const V p = o + d * (antes + dt / 2);
        antes = hasta;
        const Aire a = aire(p);
        camino += pierde(a) * dt;
        const V luz = llega(p, sol);
        // Lo que rebota más de una vez, aproximado: sin esto el lado opuesto al sol queda negro.
        const double alto = largo(p) - tierra;
        const V rebote = V{.30, .52, 1.} * (.0075 * suave(-10, 5, std::asin(sol.y) * 180 / pi) * std::exp(-alto / 14));
        suma += expo(camino) * ((rayleigh * (a.r * fr) + V{1, 1, 1} * (polvo * a.m * fm)) * luz + rayleigh * a.r * rebote) * dt;
    }
    return suma * 20;
}

// El cielo entero en una tabla: el mar lo consulta millones de veces.
class Cielo {
    static constexpr int na = 720, ne = 400;
    std::vector<V> t_;
    static double alto(int j) { const double k = double(j) / (ne - 1); return k * k * pi / 2; }
  public:
    Cielo(V sol, unsigned hilos) : t_(na * ne) {
        std::vector<std::jthread> h;
        for (unsigned k = 0; k < hilos; ++k) h.emplace_back([this, sol, k, hilos] {
            for (int j = int(k); j < ne; j += int(hilos)) for (int i = 0; i < na; ++i) {
                const double e = alto(j), a = (double(i) / na - .5) * 2 * pi;
                t_[size_t(j * na + i)] = cielo({std::sin(a) * std::cos(e), std::sin(e), std::cos(a) * std::cos(e)}, sol);
            }
        });
    }
    V de(V d) const {
        const double e = std::sqrt(std::clamp(std::asin(std::clamp(d.y, 0., 1.)) / (pi / 2), 0., 1.)) * (ne - 1), a = (std::atan2(d.x, d.z) / (2 * pi) + .5) * na;
        const int j = std::min(int(e), ne - 2), i = int(a);
        const double u = a - i, v = e - j;
        const auto g = [&](int p, int q) { return t_[size_t((j + q) * na + (i + p) % na)]; };
        return mezcla(mezcla(g(0, 0), g(1, 0), u), mezcla(g(0, 1), g(1, 1), u), v);
    }
};

struct Escena {
    V sol;
    Cielo tabla;
    double brillo; // de las estrellas: acompaña al cielo, que la foto igual se aclara sola
    V doradas, altas, directa; // la luz del sol a la altura de las nubes de 3 y de 9 km, y al ras del mar
    Escena(V s, unsigned hilos) : sol(s), tabla(s, hilos), brillo(std::min(1., std::pow(tabla.de({0, 1, 0}).z / .0125, .8))), doradas(llega({0, tierra + 4.5, 0}, s)), altas(llega({0, tierra + 9, 0}, s)), directa(llega({0, tierra + .3, 0}, unidad({s.x, std::max(s.y, .004), s.z}))) {}

    V fondo(V d, bool estrellas) const {
        V c = tabla.de(d);
        const double noche = suave(.05, .004, c.y);
        if (estrellas && noche > 0 && d.y > .02) c += luces(d) * (noche * brillo * suave(.02, .35, d.y));
        const double mu = punto(d, sol);
        if (mu > .9998) {
            const double q = std::acos(std::min(1., mu)) / .0075; // apenas más grande que el real, como se lo recuerda
            if (q < 1) c += directa * ((.4 + .6 * std::sqrt(1 - q * q)) * 260 * suave(1, .93, q));
        }
        // Cirros: vetas finas y altas, encendidas desde abajo por el sol que ya no se ve.
        if (d.y > .004) {
            const double t = 9 / (d.y + .035), x = d.x * t, z = d.z * t;
            const double tuerce = nube(x * .02, z * .02, 3, 11) * 5;
            const double n = nube(x * .035 + tuerce * .35, z * .16 + tuerce, 6, 31), banda = nube(x * .012, z * .02, 2, 77);
            const double q = suave(.02, .62, n + banda * .9 - .02) * suave(.004, .05, d.y) * .75;
            const V luz = altas * (2.2 + 9 * std::pow(std::max(0., mu), 6)) * .16 + c * .55;
            c = mezcla(c, luz, q * .8);
        }
        // Un banco bajo y lejano, a contraluz.
        if (d.y > 0 && d.y < .12) {
            const double a = std::atan2(d.x, d.z), n = nube(a * 5, d.y * 42, 6, 211) + .5 * nube(a * 1.7, d.y * 9, 3, 5);
            const double q = suave(.05, .42, n) * suave(0, .012, d.y) * suave(.115, .04, d.y);
            c = mezcla(c, c * .42 + doradas * (.05 + .5 * std::pow(std::max(0., mu), 24)), q * .8);
        }
        return c;
    }
    static V luces(V d) {
        V s;
        for (int capa = 0; capa < 3; ++capa) {
            const double k = 90 << capa, u = std::atan2(d.x, d.z) * k, v = std::asin(d.y) * k;
            const int i = int(std::floor(u)), j = int(std::floor(v));
            const uint32_t m = 900 + uint32_t(capa);
            if (dado(i, j, m) > .045) continue;
            const double px = u - i - .2 - .6 * dado(i, j, m + 10), py = v - j - .2 - .6 * dado(i, j, m + 20), r2 = (px * px + py * py) / (k * k) * 1.6e6;
            const double b = std::pow(dado(i, j, m + 30), 9) * 1.6 + .02, t = dado(i, j, m + 40);
            s += V{.75 + .4 * t, .85 + .05 * t, 1.15 - .35 * t} * (b * std::exp(-r2 * 1.9));
        }
        return s * .10;
    }
    // El agua: olas de muchos tamaños que se suman; lejos se ven aplastadas y espejan la franja de luz.
    V mar(V d, double ojo, Azar &azar) const {
        const double t = ojo / std::max(1e-5, -d.y), x = d.x * t, z = d.z * t;
        double px = 0, pz = 0, largoOla = 34, fuerza = .030;
        for (int i = 0; i < 22; ++i) {
            const double a = (dado(i, 3, 5) - .5) * 2.2 + .5, kx = std::sin(a), kz = std::cos(a), k = 2 * pi / largoOla;
            const double se_ve = std::exp(-std::pow(t * .0011 / largoOla * 3, 2)); // las que entran varias por punto se vuelven brillo, abajo
            const double f = (x * kx + z * kz) * k + dado(i, 9, 5) * 40 + nube(x / largoOla * .23, z / largoOla * .23, 2, 400 + uint32_t(i)) * 5;
            const double p = fuerza * se_ve * std::exp(std::sin(f) - 1) * std::cos(f) * 2.1;
            px += p * kx; pz += p * kz;
            largoOla *= .78; fuerza *= .985;
        }
        const double r = std::sqrt(-2 * std::log(1 - azar())), w = 2 * pi * azar(), resto = .020 + .075 * suave(20, 900, t);
        px += r * std::cos(w) * resto; pz += r * std::sin(w) * resto;
        V n = unidad({-px, 1, -pz});
        double c = -punto(d, n);
        if (c < .01) { n = unidad({px, 1, pz}); c = std::max(.01, -punto(d, n)); } // de lejos solo se ven las caras que miran para acá
        V e = d + n * (2 * c);
        e.y = std::abs(e.y);
        const double f = .02 + .98 * std::pow(1 - std::min(1., c), 5);
        const V hondo = tabla.de({0, 1, 0}) * V{.10, .36, .50};
        const V agua = fondo(unidad(e), false) * f + hondo * (1 - f);
        return mezcla(agua, tabla.de(unidad({d.x, .004, d.z})), 1 - std::exp(-t / 14000)); // la bruma junta el mar con el cielo
    }
};

// El resplandor de lo muy brillante, como en un lente: la foto achicada, borrosa y sumada. Tres tamaños.
void resplandor(std::vector<V> &foto, int W, int H, double tope) {
    constexpr int k = 8;
    const int w = W / k, h = H / k;
    std::vector<V> chica(size_t(w * h)), a, b;
    for (int y = 0; y < h * k; ++y) for (int x = 0; x < w * k; ++x) {
        const V c = foto[size_t(y) * size_t(W) + size_t(x)];
        const double g = std::max({c.x, c.y, c.z});
        if (g > tope) chica[size_t((y / k) * w + x / k)] += c * (std::min(1., 40 * tope / g) * (1 - tope / g) / (k * k));
    }
    for (const auto &[ancho, fuerza] : {std::pair{.006, .30}, {.025, .22}, {.09, .20}}) {
        const double s = ancho * h; const int r = int(s * 3) + 1;
        std::vector<double> g; double t = 0;
        for (int i = -r; i <= r; ++i) t += g.emplace_back(std::exp(-i * i / (2 * s * s)));
        a = chica;
        for (const bool lado : {true, false}) {
            b.assign(a.size(), {});
            for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) for (int i = -r; i <= r; ++i) {
                const int u = lado ? x + i : x, v = lado ? y : y + i;
                if (u >= 0 && v >= 0 && u < w && v < h) b[size_t(y * w + x)] += a[size_t(v * w + u)] * (g[size_t(i + r)] / t);
            }
            a.swap(b);
        }
        for (int y = 0; y < H; ++y) for (int x = 0; x < W; ++x) {
            const double fx = std::clamp((x + .5) / k - .5, 0., w - 1.001), fy = std::clamp((y + .5) / k - .5, 0., h - 1.001);
            const int i = int(fx), j = int(fy);
            const auto q = [&](int m, int n) { return a[size_t((j + n) * w + i + m)]; };
            foto[size_t(y) * size_t(W) + size_t(x)] += mezcla(mezcla(q(0, 0), q(1, 0), fx - i), mezcla(q(0, 1), q(1, 1), fx - i), fy - j) * fuerza;
        }
    }
}
// De luz a pantalla: curva de película (Hable), que no quema los naranjas, más contraste al medio, y un poco de grano para que el degradé no se vea a escalones.
double mezclaS(double x) { return std::lerp(x, x * x * (3 - 2 * x), .55); }
double pelicula(double x) { const auto h = [](double v) { return (v * (.15 * v + .05) + .004) / (v * (.15 * v + .5) + .06) - .02 / .3; }; return h(x) / h(9.); }
}

int main(int n, char **v) {
    if (n < 5) { std::puts("horizonte ANCHO ALTO SOL SALIDA.ppm [muestras] [luz]"); return 1; }
    const int W = std::atoi(v[1]), H = std::atoi(v[2]), muestras = n > 5 ? std::atoi(v[5]) : 16;
    const double alto = std::atof(v[3]) * pi / 180, lado = .22, luz = n > 6 ? std::atof(v[6]) : 1;
    const V sol = unidad({std::sin(lado) * std::cos(alto), std::sin(alto), std::cos(lado) * std::cos(alto)});
    const unsigned hilos = std::max(1, std::atoi(std::getenv("HILOS") ? std::getenv("HILOS") : "2"));
    const Escena e(sol, hilos);
    std::vector<V> foto(size_t(W) * size_t(H));
    const double zoom = 1.25, horizonte = .36; // el horizonte, a esa altura de la pantalla
    {
        std::vector<std::jthread> h;
        for (unsigned k = 0; k < hilos; ++k) h.emplace_back([&, k] {
            for (int y = int(k); y < H; y += int(hilos)) {
                Azar azar(uint64_t(y) + 1);
                for (int x = 0; x < W; ++x) {
                    V s;
                    for (int m = 0; m < muestras; ++m) {
                        const double a = (x + azar() - W / 2.) / H / zoom, b = ((H - y - azar()) / H - horizonte) / zoom;
                        const V d = unidad({a, b, 1});
                        s += b >= 0 ? e.fondo(d, true) : e.mar(d, 14, azar);
                    }
                    foto[size_t(y) * size_t(W) + size_t(x)] = s * (1. / muestras);
                }
            }
        });
    }
    // La luz se acomoda sola a la escena, como un ojo.
    double suma = 0;
    for (const V &c : foto) suma += std::log(1e-5 + .2126 * c.x + .7152 * c.y + .0722 * c.z);
    const double expone = .20 * luz / std::exp(suma / double(foto.size()));
    resplandor(foto, W, H, 1.6 / expone);
    std::FILE *f = std::fopen(v[4], "wb");
    if (!f) { std::perror(v[4]); return 1; }
    std::fprintf(f, "P6\n%d %d\n255\n", W, H);
    Azar azar(77);
    std::vector<unsigned char> fila(size_t(W) * 3);
    for (int y = 0; y < H; ++y) {
        for (int x = 0; x < W; ++x) {
            V c = foto[size_t(y) * size_t(W) + size_t(x)] * expone;
            const double g = .2126 * c.x + .7152 * c.y + .0722 * c.z;
            c = mezcla(c, V{1, .93, .80} * g, .85 * suave(1.2, 9, g)); // lo muy brillante se va al blanco
            const std::array<double, 3> q{c.x, c.y, c.z};
            const double u = double(x) / W - .5, w = double(y) / H - .5, borde = 1 - .35 * (u * u + w * w);
            for (size_t i = 0; i < 3; ++i) {
                const double t = std::max(0., pelicula(std::max(0., g + (q[i] - g) * 1.22) * borde));
                const double b = std::pow(std::min(1., t), 1 / 2.2), s = mezclaS(b) + (azar() + azar() - 1) * .0035;
                fila[size_t(x) * 3 + i] = uint8_t(std::clamp(s, 0., 1.) * 255 + .5);
            }
        }
        std::fwrite(fila.data(), 1, fila.size(), f);
    }
    return std::fclose(f) ? 1 : 0;
}
