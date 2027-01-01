// SPDX-License-Identifier: GPL-3.0-only
// Dibuja el fondo de Horyzon con la placa de video: un horizonte distinto para cada semilla, con el cielo de verdad de esa hora y ese lugar.
// Qué se dibuja sale de lugar.hpp; la placa se maneja en placa.hpp; acá están los pasos de la foto, en orden.
#include "erosion.hpp"
#include "imagen.hpp"
#include "lugar.hpp"
#include "placa.hpp"
#include <bit>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <future>
#include <optional>
#include <utility>

namespace {
using namespace lugar;
using namespace placa;

float f(double x) { return float(x); }

class Pintor {
    static constexpr double Zoom = .92, Lado = 64; // km de tierra a cada lado
    static constexpr int Ruido = 128;
    const Datos &dato; const Lugar &l; const Hora &h; const std::string dir;
    const int W = int(dato("ancho", 1920)), H = int(dato("alto", 1080)), muestras = int(dato("muestras", 16)), mapa = std::clamp(int(dato("mapa", 4096)), 64, 8192);
    const double descanso = dato("descanso", 1), horizonte = l.forma == Sierras ? .46 : .34;
    const Placa placa{int(dato("placa", -1)), dato("programa", 0) > 0};
    Pasada pPasa{dir, "pasa"}, pRebote{dir, "rebote"}, pCielo{dir, "cielo"}, pTierra{dir, "tierra"}, pBosque{dir, "bosque"}, pRuido{dir, "ruido3"}, pPuntos{dir, "puntos", "puntos.vert.glsl"}, pAves{dir, "aves", "aves.vert.glsl"}, pChico{dir, "chico"}, pMide{dir, "mide"}, pFinal{dir, "final"};
    Tela tPasa = tela(512, 128, GL_RGBA16F), tRebote = tela(64, 32, GL_RGBA16F), tCielo = tela(720, 400, GL_RGBA16F, GL_LINEAR, GL_REPEAT), tTierra = tela(l.forma ? mapa : 4, l.forma ? mapa : 4, GL_R32F);
    Tela tBosque = tela(l.forma ? mapa / 2 : 4, l.forma ? mapa / 2 : 4, GL_R8);
    Tela mini = tela(192, 108, GL_RGBA16F), tEstrellas = tela(W, H, GL_RGBA16F, GL_NEAREST), foto = tela(W, H, GL_RGBA16F);
    std::optional<Pasada> pEscena; // tarda en prepararse: se hace mientras llueve
    GLuint tRuido = 0, tLuna = 0;
    std::vector<float> chica; // la miniatura; en el cuarto valor, cuánto cielo se ve
    double ojo = l.forma == Costa ? .075 : l.forma == Lago ? .03 : .014, expone = 0, techo = l.forma == Sierras ? 2.3 : 3.2; // en la costa, desde un acantilado. techo: más alto que eso no hay cerros

    static std::vector<float> leer(const Tela &t, int x, int y, int w, int a) {
        std::vector<float> q(size_t(w) * size_t(a) * 4); gl.BindFramebuffer(GL_FRAMEBUFFER, t.f); gl.ReadPixels(x, y, w, a, GL_RGBA, GL_FLOAT, q.data()); return q;
    }
    Pasada &comun(Pasada &p) const {
        return p.usar().con("sol", h.sol).con("luna", h.luna).con("lunaE", h.lunaE).con("bruma", l.bruma).con("SOLE", 20 * std::pow(10, entre(h.altoSol, {{-18, 4.3}, {-6, 1.5}, {0, 0}})));
    }

    // El relieve grande, sin el detalle, se gasta con el procesador, en otro hilo: mientras, la placa adelanta lo demás. Devuelve cuánto se llevó el agua.
    std::future<erosion::Alturas> llover() {
        if (l.forma == Mar) return {};
        pTierra.usar().con("lado", Lado).entero("lugar", l.forma).con("sitio", l.x, l.y).con("abra", l.costado * std::tan(l.corre * grado));
        const int n = std::min(int(dato("erosion", 1024)), int(std::bit_floor(unsigned(mapa / 2)))); if (n <= 0) return {};
        const Tela chico = tela(n, n, GL_R32F); pTierra.entero("detalle", 7).entero("gasto", 0).tex("tGasto", 0); deAPoco(pTierra, chico, descanso);
        const std::vector<float> q = leer(chico, 0, 0, n, n);
        erosion::Alturas piso(size_t(n) * size_t(n)); for (size_t i = 0; i < piso.size(); ++i) piso[i] = q[i * 4];
        return std::async(std::launch::async, [this, piso = std::move(piso), n] { erosion::Alturas g = erosion::gastar(piso, n, Lado); techo = double(std::ranges::max(g)) + .12; for (size_t i = 0; i < g.size(); ++i) g[i] -= piso[i]; return g; });
    }
    void tierra(std::future<erosion::Alturas> lluvia) {
        if (l.forma == Mar) return;
        GLuint gasto = 0; const bool hay = lluvia.valid();
        if (hay) {
            const erosion::Alturas g = lluvia.get(); const int n = int(std::lround(std::sqrt(double(g.size()))));
            gl.GenTextures(1, &gasto); gl.BindTexture(GL_TEXTURE_2D, gasto); gl.TexImage2D(GL_TEXTURE_2D, 0, GL_R32F, n, n, 0, GL_RED, GL_FLOAT, g.data());
            for (const GLenum filtro : {GL_TEXTURE_MIN_FILTER, GL_TEXTURE_MAG_FILTER}) gl.TexParameteri(GL_TEXTURE_2D, filtro, GL_NEAREST);
        }
        pTierra.usar().entero("detalle", 13).entero("gasto", hay).tex("tGasto", gasto); deAPoco(pTierra, tTierra, descanso);
        pBosque.usar().tex("tTierra", tTierra.t).con("lado", Lado).con("sitio", l.x, l.y).con("nieve", l.nieve); deAPoco(pBosque, tBosque, descanso);
        if (l.forma != Sierras) return;
        const std::vector<float> q = leer(tTierra, mapa * 451 / 1000, 0, mapa * 98 / 1000, mapa * 49 / 1000); // arriba de lo que haya cerca
        double alto = 0; for (size_t i = 0; i < q.size(); i += 4) alto = std::max(alto, double(q[i])); ojo = alto + l.sobre;
    }
    void tablas() {
        comun(pPasa).en(tPasa);
        comun(pRebote).tex("tPasa", tPasa.t).en(tRebote);
        comun(pCielo).tex("tPasa", tPasa.t).tex("tRebote", tRebote.t).con("ojo", ojo); deAPoco(pCielo, tCielo, descanso);
    }
    void ruidoDeNubes() {
        GLuint fr = 0; gl.GenTextures(1, &tRuido); gl.BindTexture(GL_TEXTURE_3D, tRuido); gl.TexStorage3D(GL_TEXTURE_3D, 6, GL_RGBA8, Ruido, Ruido, Ruido);
        for (const GLenum q : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T, GL_TEXTURE_WRAP_R}) gl.TexParameteri(GL_TEXTURE_3D, q, GL_REPEAT);
        gl.TexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_NEAREST);
        gl.GenFramebuffers(1, &fr); pRuido.usar();
        for (int z = 0; z < Ruido; ++z) { gl.BindFramebuffer(GL_FRAMEBUFFER, fr); gl.FramebufferTextureLayer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, tRuido, 0, z); pRuido.con("capa", (z + .5) / Ruido).en({tRuido, fr, Ruido, Ruido}); if (z % 8 == 7) gl.Finish(); }
        gl.GenerateMipmap(GL_TEXTURE_3D);
    }
    void mapaDeLuna() {
        std::ifstream i(dir + "/../datos/luna.pgm", std::ios::binary); std::string t; int w = 0, a = 0, m = 0; i >> t >> w >> a >> m; i.get();
        std::vector<char> q(w > 0 && w <= 4096 && a > 0 && a <= 4096 ? size_t(w) * size_t(a) : 0);
        if (t != "P5" || q.empty() || !i.read(q.data(), std::streamsize(q.size()))) mal("falta el mapa de la luna");
        gl.GenTextures(1, &tLuna); gl.BindTexture(GL_TEXTURE_2D, tLuna); gl.TexImage2D(GL_TEXTURE_2D, 0, GL_R8, w, a, 0, GL_RED, GL_UNSIGNED_BYTE, q.data()); gl.GenerateMipmap(GL_TEXTURE_2D);
        gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        for (const GLenum b : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T}) gl.TexParameteri(GL_TEXTURE_2D, b, GL_CLAMP_TO_EDGE);
    }

    Pasada &escena(const Tela &x, int pasadas) {
        const double corre = std::fmod(h.cuando, 86400) / 3600 * 4, k = expone > 0 ? 1 / expone : 0; // el viento, en km; y cuánto hay que subir lo que no depende del sol
        const int n = l.nubes;
        return comun(*pEscena).tex("tPasa", tPasa.t).tex("tCielo", tCielo.t).tex("tTierra", tTierra.t).tex("tBosque", tBosque.t).con("arboles", l.forma == Mar ? 0 : dato("arboles", 8)).tex("tRuido", tRuido, GL_TEXTURE_3D).tex("tEstrellas", tEstrellas.t).tex("tLuna", tLuna)
            .con("tam", x.w, x.h).con("zoom", Zoom).con("horizonte", horizonte).con("ojo", ojo).con("pasadas", pasadas)
            .entero("lugar", l.forma).con("lado", Lado).con("sitio", l.x, l.y).con("maxTierra", techo).con("nieve", l.nieve).con("niebla", l.niebla)
            .con("cubre", l.cubre * (1 - .22 * h.noche)).con("base", std::max(n == Manto ? 1.5 : 1.3, ojo + .12)).con("alto", n == Pocas ? 1.5 : n == Muchas ? 2.4 : .8).con("arriba", n == Pocas ? 3 : 1, n == Pocas ? 12 : n == Muchas ? 9 : 4).con("cirros", l.cirros).con("viento", l.x * .3 + corre, l.y * .3 + corre * .4)
            .con("luz", h.mandaSol() ? h.sol : h.luna).con("luzE", h.mandaSol() ? 1 : h.lunaE).con("halos", .9 * k, h.a.llena).con("solR", .0085)
            .con("lunaR", .027).con("lunaArriba", h.camara({0, 0, 1})).con("ceniza", .035 * (1 - h.a.llena)).con("lunaB", entre(h.altoSol, {{-12, 3.4}, {-3, 2.2}, {8, 1.0}}) * k)
            .con("polo", h.camara(poloGalaxia)).con("centro", h.camara(centroGalaxia)).con("lactea", .40 * h.noche * (1 - .7 * h.lunaTapa) * k);
    }
    // Primero una miniatura, para saber cuánta luz hay: la foto se acomoda sola, como un ojo, pero de noche no aclara tanto.
    void medirLuz() {
        const Tela medida = tela(128, 72, GL_RGBA16F);
        escena(mini, 1).en(mini); chica = leer(mini, 0, 0, mini.w, mini.h);
        pMide.usar().tex("tFoto", mini.t).en(medida); const std::vector<float> m = leer(medida, 0, 0, medida.w, medida.h);
        double suma = 0; std::vector<float> luces; for (size_t i = 0; i < m.size(); i += 4) { suma += double(m[i]); luces.push_back(m[i]); }
        const auto claro = luces.end() - std::ssize(luces) / 64; std::ranges::nth_element(luces, claro); // lo más claro, sin contar el sol
        const double tope = entre(h.altoSol, {{-12, .8}, {-2, 1.6}}) / std::exp(double(*claro)), medio = .15 * entre(h.altoSol, {{-18, .34}, {-9, .5}, {-5, .95}, {-2, 1.15}, {1.2, 1.15}, {7, 1.4}, {38, 2.0}}) / std::exp(suma / double(luces.size()));
        expone = dato("luz", 1) * std::min(tope, medio);
    }

    struct EnFoto { V c; double x, y; }; // x, y: de 0 a 1 en el alto de la foto, con x desde el centro
    EnFoto enFoto(const V &estrella) const { const V c = h.camara(estrella); const double k = 2 / (1 + c.z) * Zoom; return {c, k * c.x, k * c.y + horizonte}; }
    bool cielo(double x, double y) const { return chica[size_t(std::clamp(int(y * mini.h), 0, mini.h - 1) * mini.w + std::clamp(int((x * H / W + .5) * mini.w), 0, mini.w - 1)) * 4 + 3] >= .6F; } // ¿ahí no hay nada adelante?
    // Solo las tres constelaciones más conocidas que entran enteras y sin nada adelante: cortadas no se reconocen y ensucian.
    std::vector<Linea> visibles(const std::vector<Linea> &lineas) const {
        const auto entera = [&](const Linea &k) { return std::ranges::all_of(k.p, [&](const V &e) { const EnFoto q = enFoto(e); return q.c.z >= .1 && q.c.y >= .09 && q.y <= .97 && std::abs(q.x) <= .48 * W / H; }); };
        const auto tapado = [&](const V &e) { const EnFoto q = enFoto(e); return !cielo(q.x, q.y); };
        const auto libre = [&](const Linea &k) { for (size_t i = 1; i < k.p.size(); ++i) for (int j = 0; j <= 6; ++j) if (tapado(unidad(k.p[i - 1] * (1 - j / 6.) + k.p[i] * (j / 6.)))) return false; return true; };
        std::map<std::string, double> va;
        for (const Linea &k : lineas) { double &g = va.try_emplace(k.id, gustos().contains(k.id) ? gustos().at(k.id) : k.rango == 1 ? 1 : .3).first->second; if (g > 0 && !(entera(k) && libre(k))) g = 0; }
        std::vector<std::pair<double, std::string>> mejores; for (const auto &[id, g] : va) if (g > 0) mejores.emplace_back(-g, id);
        std::ranges::sort(mejores); mejores.resize(std::min<size_t>(3, mejores.size()));
        std::vector<Linea> r; for (const Linea &k : lineas) if (std::ranges::contains(mejores, k.id, &std::pair<double, std::string>::second)) r.push_back(k);
        return r;
    }
    void estrellas(const std::vector<Linea> &lineas) {
        if (h.noche <= 0) return;
        const std::vector<Linea> van = visibles(lineas);
        std::vector<V> puntas; for (const Linea &k : van) puntas.insert(puntas.end(), k.p.begin(), k.p.end());
        Puntos p, q; const double luz = h.noche * (1 - .45 * h.lunaTapa) / expone * 17, luzLinea = dato("lineas", .15) * h.noche / expone;
        std::ifstream fe(dir + "/../datos/estrellas.txt");
        for (double r, d, mag, bv; fe >> r >> d >> mag >> bv;) {
            // Las estrellas que unen se ven siempre, aunque sean débiles: una línea que termina en la nada no se entiende.
            const V x = de(r, d); if (std::ranges::any_of(puntas, [&](const V &e) { return punto(e, x) > .999997; })) mag = std::min(mag, 3.);
            const V c = colorEstrella(bv) * (luz * std::pow(10, -.31 * mag));
            p.push_back({f(x.x), f(x.y), f(x.z), f(1.15 + .75 * std::max(0., 3.2 - mag)), f(c.x), f(c.y), f(c.z), f(.012 + .03 * std::max(0., 2. - mag))});
        }
        for (const Linea &k : van) for (size_t i = 1; i < k.p.size(); ++i) { const V &a = k.p[i - 1], &b = k.p[i]; q.push_back({f(a.x), f(a.y), f(a.z), 0, f(b.x), f(b.y), f(b.z), f(luzLinea)}); }
        pPuntos.usar().con("ecuatorial", h.camara).con("tam", W, H).con("zoom", Zoom).con("horizonte", horizonte);
        pPuntos.entero("lineas", 0); dibujarPuntos(p, tEstrellas, true);
        pPuntos.entero("lineas", 1); dibujarPuntos(q, tEstrellas, true);
    }

    void sacarFoto() {
        Pasada &p = escena(foto, muestras); gl.BlendFunc(GL_ONE, GL_ONE);
        for (int i = 0; i < muestras; ++i) { p.con("vuelta", i); gl.Enable(GL_BLEND); deAPoco(p, foto, descanso); gl.Disable(GL_BLEND); }
    }
    // Una bandada, si es de día o casi: una V acostada en el aire, con la punta adelante, y todas mirando para donde van. Lejos se ven a contraluz.
    void aves(uint64_t semilla) {
        Azar al{std::mt19937_64(semilla * 31 + uint64_t(h.cuando / 600))};
        if (dato("aves", h.altoSol > -5 && al(0, 1) < .6 ? 1 : 0) <= 0) return;
        const int n = 7 + int(al(0, 15)), izquierda = int(al(.35, .65) * n); // los brazos casi nunca son iguales
        const double lejos = Zoom * 1440 / al(13, 23); // todo se mide en alas
        double x = 0, y = 0; for (int i = 0; i < 20; ++i) { x = (al(.2, .8) - .5) * W / H; y = al(.62, .86); if (cielo(x - .13, y - .09) && cielo(x + .13, y - .09)) break; } // no delante de una montaña
        x /= 2 * Zoom; y = (y - horizonte) / (2 * Zoom); const double r = x * x + y * y;
        const V centro = V{2 * x, 2 * y, 1 - r} * (lejos / (1 + r));
        const double va = std::atan2(centro.x, centro.z) + (al(0, 1) < .5 ? -1 : 1) * al(74, 106) * grado; // cruza de lado: en diagonal, la V se ve como una L
        const V adelante{std::sin(va), 0, std::cos(va)}, costado{adelante.z, 0, -adelante.x}, arriba{0, 1, 0};
        const auto enPuntos = [&](const V &p) { const V c = unidad(p); const double k = 2 / (1 + c.z) * Zoom * H; return V{k * c.x + W / 2., k * c.y + horizonte * H, 0}; };
        const auto eje = [&](const V &e) { return enPuntos(centro + e) + enPuntos(centro) * -1; };
        Puntos b;
        for (int i = 0; i < n; ++i) {
            const int k = i <= izquierda ? i : i - izquierda; const double lado = i <= izquierda ? -1 : 1, aleteo = al(0, 6.28);
            const V p = centro + adelante * ((n / 4. - k) * 1.5 + al(-.3, .3)) + costado * (lado * k * 1.7 + al(-.25, .25)) + arriba * al(-.3, .3), q = enPuntos(p);
            const double codo = .05 + .17 * std::sin(aleteo);
            b.push_back({f(q.x), f(q.y), f(lejos / std::sqrt(punto(p, p))), 0, f(codo), f(codo + .30 * std::sin(aleteo - .9)), 0, 0});
        }
        const double sobra = double(std::ranges::max(b, {}, [](const auto &q) { return q[1]; })[1]) - H * .95; if (sobra > 0) for (auto &q : b) q[1] -= f(sobra); // que entre entera
        const V a = eje(adelante), c = eje(costado), u = eje(arriba); const double g = .035 / expone;
        pAves.usar().con("tam", W, H).con("color", V{g, g * .95, g}).con("adelante", a.x, a.y).con("costado", c.x, c.y).con("arriba", u.x, u.y).con("uno", std::hypot(u.x, u.y)); dibujarPuntos(b, foto, false);
    }
    // El resplandor, en varios tamaños, y a los colores de la pantalla.
    Tela revelar() {
        std::vector<Tela> chicos; Tela antes = foto; const auto pasar = [&](const Tela &de, const Tela &a, double agranda, double tope) { pChico.usar().tex("tFoto", de.t).con("agranda", agranda).con("tope", tope).con("px", 1. / de.w, 1. / de.h).en(a); };
        for (int i = 1; i <= 6; ++i) { const Tela x = tela(std::max(2, W >> i), std::max(2, H >> i), GL_RGBA16F); pasar(antes, x, 0, i > 1 ? 0 : 1.5 / expone); chicos.push_back(x); antes = x; }
        gl.BlendFunc(GL_ONE, GL_ONE);
        for (size_t i = 5; i > 0; --i) { gl.Enable(GL_BLEND); pasar(chicos[i], chicos[i - 1], dato("resplandor", .25), 0); gl.Disable(GL_BLEND); }
        const Tela fin = tela(W, H, GL_RGBA8);
        pFinal.usar().tex("tFoto", foto.t).tex("tBrillo", chicos[0].t).con("expone", expone).con("satura", entre(h.altoSol, {{-12, 1.05}, {0, 1.12}, {30, 1.15}})).con("blanco", V{1, 1, 1} + V{-.20, -.06, .16} * h.noche).en(fin);
        return fin;
    }
    void guardar(const Tela &fin, const std::string &sale) const {
        imagen::Puntos px(size_t(W) * size_t(H) * 4); gl.BindFramebuffer(GL_FRAMEBUFFER, fin.f); gl.ReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px.data());
        if (const GLenum e = gl.GetError()) mal("la placa se quejó: " + std::to_string(e));
        imagen::guardar(px, W, H, sale);
    }

  public:
    Pintor(const Datos &d, const Lugar &lugar, const Hora &hora, std::string dibujos) : dato(d), l(lugar), h(hora), dir(std::move(dibujos)) {
        if (muestras < 1 || muestras > 512) mal("muestras que no van");
        gl.PixelStorei(GL_UNPACK_ALIGNMENT, 1); gl.PixelStorei(GL_PACK_ALIGNMENT, 1);
    }
    void pintar(const std::string &sale, const std::vector<Linea> &lineas, uint64_t semilla) {
        std::future<erosion::Alturas> lluvia = llover();
        pEscena.emplace(dir, "escena"); ruidoDeNubes(); mapaDeLuna();
        tierra(std::move(lluvia)); tablas(); medirLuz(); estrellas(lineas); sacarFoto(); aves(semilla);
        guardar(revelar(), sale);
    }
    std::string nombre() const { return reinterpret_cast<const char *>(gl.GetString(GL_RENDERER)); }
};

void dibujar(const std::string &sale, const std::string &dir, const Datos &dato) {
    for (const char *n : {"ancho", "alto"}) if (const double x = dato(n, 1080); x < 16 || x > 8192) mal("medidas que no van");
    const auto semilla = uint64_t(dato("semilla", 1)); const std::vector<Linea> lineas = constelaciones(dir + "/../datos/constelaciones.txt");
    const Lugar l(semilla, dato); const Hora h(dato("cuando", double(std::time(nullptr))), dato("lat", -34.6), dato("lon", -58.4), l, lineas, dato);
    Pintor p(dato, l, h, dir); p.pintar(sale, lineas, semilla);
    std::printf("lugar=%d nubes=%d sol=%.1f luna=%.1f llena=%.2f rumbo=%.0f placa=%s\n", l.forma, l.nubes, h.altoSol, h.altoLuna, h.a.llena, h.rumbo, p.nombre().c_str());
}
}

int main(int n, char **v) {
    if (n < 2) { std::puts("horyzon-fondo SALIDA.jpg|.ppm [ancho= alto= lat= lon= cuando= semilla= lugar=0..4 nubes=0..3 aves= erosion= muestras= luz= placa= descanso= ...]"); return 1; }
    try {
        Datos d;
        for (int i = 2; i < n; ++i) { const std::string s = v[i]; const size_t k = s.find('='); if (k == std::string::npos) mal("no entiendo " + s); d.v[s.substr(0, k)] = std::stod(s.substr(k + 1)); }
        const char *dir = std::getenv("HORYZON_DIBUJO");
        dibujar(v[1], dir ? dir : (std::filesystem::canonical("/proc/self/exe").parent_path().parent_path() / "fondo/dibujo").string(), d);
        return 0;
    } catch (const SinPlaca &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 77;
    } catch (const std::exception &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 1; }
}
