// SPDX-License-Identifier: GPL-3.0-only
// Dibuja el fondo de Horyzon con la placa de video: un horizonte distinto para cada semilla, con el cielo de verdad de esa hora y ese lugar.
// Qué se dibuja sale de lugar.hpp; la placa se maneja en placa.hpp; acá están los pasos de la foto, en orden.
#include "erosion.hpp"
#include "imagen.hpp"
#include "lugar.hpp"
#include "placa.hpp"
#include "plantas.hpp"
#include <bit>
#include <cstdio>
#include <cstdlib>
#include <malloc.h>
#include <ctime>
#include <future>
#include <optional>
#include <utility>

namespace {
using namespace lugar;
using namespace placa;

float f(double x) { return float(x); }

// Lo que cambia con la altura del sol: pares de grados y valor, unidos con rectas. Se eligieron mirando fotos de cada hora: cambiar un valor cambia solo ese rato.
using Curva = std::initializer_list<std::pair<double, double>>;
constexpr Curva sube{{-18, 4.3}, {-6, 1.5}, {0, 0}};                         // ceros que se le suman a la luz del sol bajo el horizonte, para que los números no queden demasiado chicos
constexpr Curva clarea{{-18, .34}, {-9, .5}, {-5, .95}, {-2, 1.15}, {1.2, 1.15}, {7, 1.4}, {38, 2.0}}; // cuánto abre el ojo: de noche, poco, o parecería de día
constexpr Curva topeClaro{{-12, .8}, {-2, 1.6}};                             // y cuánto deja pasar lo más claro
constexpr Curva lunaVista{{-12, 3.4}, {-3, 2.2}, {8, 1.0}};                  // cuánto brilla la luna en la foto
constexpr Curva satura{{-12, 1.05}, {0, 1.12}, {30, 1.15}};                  // qué tan vivos salen los colores
constexpr V Arena{.46, .27, .13}, FlorAmarilla{.75, .62, .08}, FlorBlanca{.72, .70, .74}, FlorVioleta{.42, .16, .55};
constexpr V TinteNoche{-.20, -.06, .16};                                     // de noche, todo tira a azul

class Pintor {
    static constexpr double LuzSol = 20, GrisMedio = .15, ClareaNieve = .22, ClareaGris = 1.3;  // la luz del sol; a qué gris se lleva el promedio de la foto; cuánto más con nieve; y cuánto más bajo la lluvia, que es toda gris
    static constexpr double NubesNoche = .22, SobreOjo = .12;                // de noche, menos nubes, para que se vean las estrellas; y siempre por arriba del que mira (km)
    static constexpr double Playa = .012, SinPlaya = 1e-4, LimiteNevado = 1.9, CercaCerro = .05; // km. LimiteNevado: hasta qué alto hay árboles cuando está todo nevado
    static constexpr double LuzEstrella = 17, Magnitud = .31;                // cuánto baja el brillo por magnitud: lo de verdad es .4, pero las débiles no se verían
    static constexpr double MismaEstrella = .999997, MagUnida = 3;           // coseno de una décima de grado; y el brillo mínimo de las que unen una figura
    static constexpr double Zoom = .92, Lado = 64; // km de tierra a cada lado
    static constexpr int Ruido = 128;                 // puntos por lado del cubo de ruido de las nubes
    static constexpr int Techo = 512, Techo2 = 64;    // los dos mapas de lo más alto que hay, para saltear aire
    static constexpr int CapasGrandes = 7, Capas = 13; // capas de relieve: las que se gastan con lluvia, y todas
    static constexpr int MapaMin = 64, MapaMax = 8192, MuestrasMax = 512, LunaMax = 4096;
    static constexpr double SolRadio = .0085, LunaRadio = .027; // en radianes: el doble y seis veces lo de verdad, que en una foto tan ancha serían un puntito
    static constexpr double Resplandor = .9, VerLactea = .40, LunaTapa = .7, Ceniza = .035; // cuánto brilla el halo del sol y la Vía Láctea; cuánto la tapa la luna; y la parte oscura de la luna, que alumbra la Tierra
    static constexpr double DetalleFino = .12; // km: lo más que puede subir un cerro al sumarle las capas chicas
    static constexpr double SegundosHora = 3600;
    const Datos &dato; const Lugar &l; const Hora &h; const std::string dir;
    const int W = int(dato("ancho", 1920)), H = int(dato("alto", 1080)), muestras = int(dato("muestras", 16)), mapa = std::clamp(int(dato("mapa", 4096)), MapaMin, MapaMax);
    const double descanso = dato("descanso", 1), horizonte = l.f.horizonte;
    const Placa placa{int(dato("placa", -1)), dato("programa", 0) > 0};
    Pasada pPasa{dir, "pasa"}, pRebote{dir, "rebote"}, pCielo{dir, "cielo"}, pTierra{dir, "tierra"}, pBosque{dir, "bosque"}, pRuido{dir, "ruido3"}, pPuntos{dir, "puntos", "puntos.vert"}, pAves{dir, "aves", "aves.vert"}, pChico{dir, "chico"}, pMide{dir, "mide"}, pFinal{dir, "final"}, pSombra{dir, "sombra"}, pNube{dir, "sombranube"}, pTecho{dir, "techo"};
    Tela tPasa = tela(512, 128, GL_RGBA16F), tRebote = tela(64, 32, GL_RGBA16F), tCielo = tela(720, 400, GL_RGBA16F, GL_LINEAR, GL_REPEAT), tTierra = tela(l.forma ? mapa : 4, l.forma ? mapa : 4, GL_R32F);
    Tela tBosque = tela(l.forma ? mapa / 2 : 4, l.forma ? mapa / 2 : 4, GL_RGBA8), tSombra = tela(l.forma ? mapa / 4 : 4, l.forma ? mapa / 4 : 4, GL_RGBA16F), tNube = tela(l.forma ? 512 : 4, l.forma ? 512 : 4, GL_R8);
    Tela tTecho = tela(l.forma ? std::min(Techo, mapa) : 4, l.forma ? std::min(Techo, mapa) : 4, GL_R32F, GL_NEAREST), tTecho2 = tela(l.forma ? Techo2 : 4, l.forma ? Techo2 : 4, GL_R32F, GL_NEAREST);
    std::optional<Plantas> plantas;
    Tela mini = tela(192, 108, GL_RGBA16F), tEstrellas = tela(h.noche > 0 ? W : 4, h.noche > 0 ? H : 4, GL_RGBA16F, GL_NEAREST), foto = tela(W, H, GL_RGBA16F);
    Pasada pClaridad{dir, "claridad"}, pFalta{dir, "falta"};
    std::optional<Pasada> pEscena; // tarda en prepararse: se hace mientras llueve
    GLuint tRuido = 0, tLuna = 0;
    std::vector<float> chica; // la miniatura; en el cuarto valor, cuánto cielo se ve
    static constexpr double VientoCae = 2.5;   // m/s de costado, en lo que cae
    static constexpr double VientoRafaga = 4; // m/s a los que avanzan las ráfagas sobre el pasto
    static constexpr std::array<double, 2> Sopla{-.928, -.371}; // hacia dónde va el viento en el mapa, de largo 1: el mismo para las nubes, el pasto y la nieve
    static constexpr std::array<double, 2> PiedrasOrilla{1.2, .2}, PiedrasCampo{.6, .1}; // hasta cuántos km se dibujan las grandes y las chicas: sobre el agua, lisa, se ven de más lejos
    const bool bajo = l.forma == Islas || l.forma == Lago || l.forma == Volcan || l.forma == Fiordo; // donde la orilla queda lejos puede haber escollos cerca
    double ojo = l.f.alto, expone = 0, techo = 3.2, cerca = bajo ? CercaCerro : .4; // en km. techo: más alto que eso no hay cerros; cerca: dónde empieza lo que se ve

    static std::vector<float> leer(const Tela &t, int x, int y, int w, int a) {
        std::vector<float> q(size_t(w) * size_t(a) * 4); gl.BindFramebuffer(GL_FRAMEBUFFER, t.f); gl.ReadPixels(x, y, w, a, GL_RGBA, GL_FLOAT, q.data()); return q;
    }
    Pasada &comun(Pasada &p) const {
        return p.usar().con("sol", h.sol).con("luna", h.luna).con("lunaE", h.lunaE).con("bruma", l.bruma).con("SOLE", LuzSol * std::pow(10, entre(h.altoSol, sube)));
    }

    // El relieve grande, sin el detalle, se gasta con el procesador, en otro hilo: mientras, la placa adelanta lo demás. Devuelve cuánto se llevó el agua.
    std::future<erosion::Alturas> llover() {
        if (l.forma == Mar) return {};
        pTierra.usar().con("lado", Lado).entero("lugar", l.forma).con("sitio", l.x, l.y).con("abra", l.costado * std::tan(l.corre * grado));
        const int n = !l.f.lluvia ? 0 : std::min(int(dato("erosion", 1024)), int(std::bit_floor(unsigned(mapa / 2)))); if (n <= 0) return {};
        const Tela chico = tela(n, n, GL_R32F); pTierra.entero("detalle", CapasGrandes).entero("gasto", 0).tex("tGasto", 0); deAPoco(pTierra, chico, descanso);
        const std::vector<float> q = leer(chico, 0, 0, n, n); gl.DeleteTextures(1, &chico.t);
        erosion::Alturas piso(size_t(n) * size_t(n)); for (size_t i = 0; i < piso.size(); ++i) piso[i] = q[i * 4];
        return std::async(std::launch::async, [this, piso = std::move(piso), n] { erosion::Alturas g = erosion::gastar(piso, n, Lado); techo = double(std::ranges::max(g)) + DetalleFino; for (size_t i = 0; i < g.size(); ++i) g[i] -= piso[i]; return g; });
    }
    void tierra(std::future<erosion::Alturas> lluvia) {
        if (l.forma == Mar) return;
        GLuint gasto = 0; const bool hay = lluvia.valid();
        if (hay) {
            const erosion::Alturas g = lluvia.get(); const int n = int(std::lround(std::sqrt(double(g.size()))));
            gl.GenTextures(1, &gasto); gl.BindTexture(GL_TEXTURE_2D, gasto); gl.TexImage2D(GL_TEXTURE_2D, 0, GL_R32F, n, n, 0, GL_RED, GL_FLOAT, g.data());
            for (const GLenum filtro : {GL_TEXTURE_MIN_FILTER, GL_TEXTURE_MAG_FILTER}) gl.TexParameteri(GL_TEXTURE_2D, filtro, GL_NEAREST);
        }
        pTierra.usar().entero("detalle", Capas).entero("gasto", hay).entero("bajo", bajo).tex("tGasto", gasto); deAPoco(pTierra, tTierra, descanso); gl.DeleteTextures(1, &gasto);
        pTecho.usar().tex("tTierra", tTierra.t).en(tTecho); pTecho.usar().tex("tTierra", tTecho.t).en(tTecho2);
        const double orilla = enLaOrilla(), limite = l.clima == Nevado ? LimiteNevado : l.nieve;
        pBosque.usar().tex("tTierra", tTierra.t).con("lado", Lado).con("sitio", l.x, l.y).con("nieve", l.nieve).con("limite", limite).con("orilla", orilla).con("arboleda", l.c.bosque * l.f.arboleda).con("sueltos", l.c.sueltos * l.f.sueltos); deAPoco(pBosque, tBosque, descanso);
        if (l.forma == Sierras) { // arriba de lo que haya cerca
            const std::vector<float> q = leer(tTierra, mapa * 451 / 1000, 0, mapa * 98 / 1000, mapa * 49 / 1000);
            double alto = 0; for (size_t i = 0; i < q.size(); i += 4) alto = std::max(alto, double(q[i])); ojo = alto + l.sobre; cerca = CercaCerro;
        } else { // parado en el suelo, si hay
            const std::vector<float> q = leer(tTierra, mapa / 2 - 1, 0, 2, 2); const double suelo = double(std::max({q[0], q[4], q[8], q[12]})); if (suelo > 0) { ojo = suelo + l.f.alto; cerca = l.f.alto * 1.4; }
        }
    }
    double enLaOrilla() const { return !l.f.agua || l.forma == Banado || l.forma == Acantilado ? SinPlaya : Playa; } // hasta qué alto es playa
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
        std::vector<char> q(w > 0 && w <= LunaMax && a > 0 && a <= LunaMax ? size_t(w) * size_t(a) : 0);
        if (t != "P5" || q.empty() || !i.read(q.data(), std::streamsize(q.size()))) mal("falta el mapa de la luna");
        gl.GenTextures(1, &tLuna); gl.BindTexture(GL_TEXTURE_2D, tLuna); gl.TexImage2D(GL_TEXTURE_2D, 0, GL_R8, w, a, 0, GL_RED, GL_UNSIGNED_BYTE, q.data()); gl.GenerateMipmap(GL_TEXTURE_2D);
        gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        for (const GLenum b : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T}) gl.TexParameteri(GL_TEXTURE_2D, b, GL_CLAMP_TO_EDGE);
    }

    // Lo que necesita cualquiera que dibuje el lugar: la tierra, la luz y las nubes.
    Pasada &mundo(Pasada &p) {
        const double corre = std::fmod(h.cuando, SegundosDia) / SegundosHora * 4; const Datos_nubes &nube = cielos[size_t(l.nubes)]; // corre: cuánto llevó el viento a las nubes desde la medianoche, a 4 km/h
        return comun(p).tex("tTierra", tTierra.t).tex("tBosque", tBosque.t).tex("tTecho", tTecho.t).tex("tTecho2", tTecho2.t).tex("tRuido", tRuido, GL_TEXTURE_3D)
            .entero("lugar", l.forma).entero("moja", l.f.agua).con("lado", Lado).con("sitio", l.x, l.y).con("maxTierra", techo).con("desde", cerca).con("ojo", ojo).con("zoom", Zoom).con("horizonte", horizonte).con("nieve", l.nieve).con("sopla", Sopla[0], Sopla[1])
            .con("cubre", l.cubre * (1 - (l.cae.fuerza > 0 ? 0 : NubesNoche) * h.noche)).con("base", std::max(nube.base, ojo + SobreOjo)).con("alto", nube.alto).con("arriba", l.cae.fuerza > 0 ? -2 : nube.abierto, l.cae.fuerza > 0 ? -1 : nube.lleno).con("viento", l.x * .3 + corre, l.y * .3 + corre * .4)
            .con("luz", h.mandaSol() ? h.sol : h.luna).con("luzE", h.mandaSol() ? 1 : h.lunaE);
    }
    // Las sombras de los cerros y de las nubes se calculan una vez: el sol no se mueve, y antes se repetían en cada punto de cada vuelta.
    void sombras() {
        if (l.forma == Mar) return;
        deAPoco(mundo(pSombra).con("mediodia", h.mediodia), tSombra, descanso); deAPoco(mundo(pNube), tNube, descanso);
    }
    Pasada &escena(const Tela &x, int pasadas) {
        const double k = expone > 0 ? 1 / expone : 0; const Planta &a = lugar::plantas[size_t(l.c.a)], &b = lugar::plantas[size_t(l.c.b)]; // k: cuánto hay que subir lo que no depende del sol
        const int clases = l.f.piedras + l.f.orilla <= 0 ? 0 : bajo || l.clima == Arido ? 2 : 1; // de piedras: ninguna, las grandes, o también las chicas, que entre el pasto no se verían
        const Datos_clima &c = l.c; const auto talla = [](const Planta &q) { return V{q.ancho, q.bajo, q.alto}; };
        return mundo(*pEscena).tex("tPasa", tPasa.t).tex("tCielo", tCielo.t).tex("tEstrellas", tEstrellas.t).tex("tLuna", tLuna).tex("tSombra", tSombra.t).tex("tSombraNube", tNube.t)
            .tex("tCopa", plantas->copa.t).tex("tHoja", plantas->hoja).tex("tPasto", plantas->pasto.t).con("hayPasto", 0)
            .con("arboles", l.forma == Mar ? 0 : dato("arboles", 8)).con("mezcla", c.mezcla).con("tope", std::max(a.alto, b.alto) * 1.03).con("pixel", 1 / (x.h * Zoom)).con("nevado", c.nevado).con("tallaA", talla(a)).con("tallaB", talla(b))
            .con("hojaA1", c.a1).con("hojaA2", c.a2).con("hojaB1", c.b1).con("hojaB2", c.b2).con("troncoA", a.tronco).con("troncoB", b.tronco)
            .con("pasto1", c.pasto).con("pasto2", c.seco).con("seca", c.sequia + l.verde + (l.forma == Costa ? .15 : 0)).con("roca1", c.roca1).con("roca2", c.roca2).con("arena", Arena).con("desierto", l.forma == Dunas ? 1 : l.clima == Arido ? .75 : 0).con("estratos", l.clima == Arido ? std::max(.5, l.f.estratos) : l.f.estratos)
            .con("orilla", enLaOrilla()).con("piedras", dato("piedras", l.f.piedras), l.f.orilla).entero("casillas", 2).entero("bajo", bajo).entero("clases", clases).con("llegan", l.f.orilla > 0 ? PiedrasOrilla[0] : PiedrasCampo[0], l.f.orilla > 0 ? PiedrasOrilla[1] : PiedrasCampo[1]).con("cerca", .30).con("pastos", l.c.altoPasto).con("flor1", FlorAmarilla).con("flor2", l.verde > 0 ? FlorBlanca : FlorVioleta).entero("mansa", l.forma == Lago || l.forma == Banado || l.forma == Fiordo)
            .con("tam", x.w, x.h).con("pasadas", pasadas).con("niebla", l.niebla).con("cirros", l.cirros).con("halos", Resplandor * k, h.a.llena).con("solR", SolRadio)
            .con("lunaR", LunaRadio).con("lunaArriba", h.camara({0, 0, 1})).con("ceniza", Ceniza * (1 - h.a.llena)).con("lunaB", entre(h.altoSol, lunaVista) * k)
            .con("polo", h.camara(poloGalaxia)).con("centro", h.camara(centroGalaxia)).con("lactea", VerLactea * h.noche * (1 - LunaTapa * h.lunaTapa) * k)
            .con("tapaCae", l.cae.tapa()).con("fuerzaCae", l.cae.fuerza).con("mojada", l.cae.nieve ? 0 : 1).con("caeCostado", VientoCae / (l.cae.nieve ? 1.1 : 6));
    }
    // Con cada altura del sol, cuánto se aclara: de noche poco, o parecería de día.
    // Primero una miniatura, para saber cuánta luz hay: la foto se acomoda sola, como un ojo, pero de noche no aclara tanto.
    void medirLuz() {
        const Tela medida = tela(128, 72, GL_RGBA16F);
        escena(mini, 1).en(mini); chica = leer(mini, 0, 0, mini.w, mini.h);
        pMide.usar().tex("tFoto", mini.t).en(medida); const std::vector<float> m = leer(medida, 0, 0, medida.w, medida.h);
        double suma = 0; std::vector<float> luces; for (size_t i = 0; i < m.size(); i += 4) { suma += double(m[i]); luces.push_back(m[i]); }
        const auto claro = luces.end() - std::ssize(luces) / 64; std::ranges::nth_element(luces, claro); // lo más claro, sin contar el sol
        const double tope = entre(h.altoSol, topeClaro) / std::exp(double(*claro)), medio = GrisMedio * entre(h.altoSol, clarea) / std::exp(suma / double(luces.size()));
        expone = dato("luz", 1) * std::min(tope, medio * (1 + ClareaNieve * l.c.nevado)) * (l.cae.fuerza > 0 ? ClareaGris : 1); // la nieve es blanca: si no, el promedio la deja gris
    }

    struct EnFoto { V c; double x, y; }; // x, y: de 0 a 1 en el alto de la foto, con x desde el centro
    EnFoto enFoto(const V &estrella) const { const V c = h.camara(estrella); const double k = 2 / (1 + c.z) * Zoom; return {c, k * c.x, k * c.y + horizonte}; }
    bool cielo(double x, double y) const { return chica[size_t(std::clamp(int(y * mini.h), 0, mini.h - 1) * mini.w + std::clamp(int((x * H / W + .5) * mini.w), 0, mini.w - 1)) * 4 + 3] >= .6F; } // ¿ahí no hay nada adelante?
    bool entera(const Linea &k) const { return std::ranges::all_of(k.p, [&](const V &e) { const EnFoto q = enFoto(e); return q.c.z >= .1 && q.c.y >= .09 && q.y <= .97 && std::abs(q.x) <= .48 * W / H; }); }
    bool libre(const Linea &k) const { // sin nada adelante de ninguna raya
        const auto tapado = [&](const V &e) { const EnFoto q = enFoto(e); return !cielo(q.x, q.y); };
        for (size_t i = 1; i < k.p.size(); ++i) for (int j = 0; j <= 6; ++j) if (tapado(unidad(k.p[i - 1] * (1 - j / 6.) + k.p[i] * (j / 6.)))) return false;
        return true;
    }
    // Solo las tres constelaciones más conocidas que entran enteras y sin nada adelante: cortadas no se reconocen y ensucian.
    std::vector<Linea> visibles(const std::vector<Linea> &lineas) const {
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
        Puntos p, q; const double luz = h.noche * (1 - .45 * h.lunaTapa) / expone * LuzEstrella, luzLinea = dato("lineas", .15) * h.noche / expone;
        std::ifstream fe(dir + "/../datos/estrellas.txt");
        for (double r, d, mag, bv; fe >> r >> d >> mag >> bv;) {
            // Las estrellas que unen se ven siempre, aunque sean débiles: una línea que termina en la nada no se entiende.
            const V x = de(r, d); if (std::ranges::any_of(puntas, [&](const V &e) { return punto(e, x) > MismaEstrella; })) mag = std::min(mag, MagUnida);
            const V c = colorEstrella(bv) * (luz * std::pow(10, -Magnitud * mag));
            p.push_back({f(x.x), f(x.y), f(x.z), f(1.15 + .75 * std::max(0., 3.2 - mag)), f(c.x), f(c.y), f(c.z), f(.012 + .03 * std::max(0., 2. - mag))});
        }
        for (const Linea &k : van) for (size_t i = 1; i < k.p.size(); ++i) { const V &a = k.p[i - 1], &b = k.p[i]; q.push_back({f(a.x), f(a.y), f(a.z), 0, f(b.x), f(b.y), f(b.z), f(luzLinea)}); }
        pPuntos.usar().con("ecuatorial", h.camara).con("tam", W, H).con("zoom", Zoom).con("horizonte", horizonte);
        pPuntos.entero("lineas", 0); dibujarPuntos(p, tEstrellas, true);
        pPuntos.entero("lineas", 1); dibujarPuntos(q, tEstrellas, true);
    }

    static constexpr int Primeras = 8, Cuadro = 64; // con estas vueltas ya se ve qué está listo; y de a cuadrados de tantos puntos (el de falta.glsl)
    static constexpr double Listo = .6 / 255;       // cuánto se puede equivocar un punto sin que se vea: más alto, más rápido y con más grano en el cielo
    void sacarFoto() {
        constexpr double R2x = .7548776662, R2y = .5698402910; // la serie R2 (Roberts, 2018): reparte los puntos parejo, sean los que sean
        const double alto = l.forma == Sierras ? l.sobre : ojo > l.f.alto ? l.f.alto : 0; // a cuánto del suelo se mira
        const double empieza = alto > 0 ? alto / std::tan(1.9 * std::atan(horizonte / Zoom / 2)) * .8 : .3; const bool hay = l.f.pasto > 0 && dato("pasto", 1) > 0;
        const bool corta = muestras > Primeras && dato("corta", 1) > 0; std::vector<Zona> zonas{{0, 0, W, H}}; Tela mitad{};
        for (int i = 0; i < muestras && !zonas.empty(); ++i) {
            // El pasto de esta vuelta, corrido menos de un punto: al promediar, los bordes quedan suaves.
            if (hay) { const double x = std::fmod(.5 + i * R2x, 1) - .5, y = std::fmod(.5 + i * R2y, 1) - .5; plantas->crecer(mundo(plantas->pPasto).tex("tSombra", tSombra.t).con("tam", W, H).con("corre", x, y).con("altoPasto", l.c.altoPasto * l.f.pasto).con("flores", l.forma == Banado ? 0 : l.c.flores).con("racha", std::fmod(h.cuando * VientoRafaga, 4096)), empieza); }
            const bool todo = !corta || i < Primeras; Pasada &p = escena(foto, todo && corta ? Primeras : muestras).con("vuelta", i).con("hayPasto", hay);
            gl.BlendFunc(GL_ONE, GL_ONE); gl.Enable(GL_BLEND); if (todo) deAPoco(p, foto, descanso); else deAPoco(p, foto, descanso, zonas); gl.Disable(GL_BLEND);
            if (corta && i + 1 == Primeras / 2) { mitad = tela(W, H, GL_R16F, GL_NEAREST); pClaridad.usar().tex("tFoto", foto.t).con("expone", expone * 2).en(mitad); } // van la mitad de las vueltas: para compararla, el doble de luz
            if (corta && i + 1 == Primeras) { zonas = faltan(mitad); soltar(mitad); }
        }
    }
    // Las partes que todavía tienen grano. Las otras, casi siempre el cielo, ya están: repetirlas no cambia nada que se vea. Mira la foto y no el reloj: la misma semilla da siempre lo mismo.
    std::vector<Zona> faltan(const Tela &mitad) {
        const Tela q = tela((W + Cuadro - 1) / Cuadro, (H + Cuadro - 1) / Cuadro, GL_R32F, GL_NEAREST);
        pFalta.usar().tex("tMitad", mitad.t).tex("tFoto", foto.t).con("expone", expone).en(q); const std::vector<float> e = leer(q, 0, 0, q.w, q.h); std::vector<Zona> r;
        for (int y = 0; y < q.h; ++y) for (int x = 0; x < q.w; ++x) {
            if (double(e[size_t(y * q.w + x) * 4]) <= Listo) continue;
            if (!r.empty() && r.back().y == y * Cuadro && r.back().x + r.back().w == x * Cuadro && r.back().w < W / 4) r.back().w += Cuadro; else r.push_back({x * Cuadro, y * Cuadro, Cuadro, Cuadro});
        }
        if (dato("tiempos", 0) > 0) { int n = 0; for (const Zona &z : r) n += z.w / Cuadro; std::fprintf(stderr, "siguen %d de %d\n", n, q.w * q.h); }
        // Lo que sigue se va a promediar entre todas las vueltas: lo que ya tiene pasa a pesar menos.
        const float k = float(Primeras) / float(muestras); gl.BlendColor(k, k, k, k); gl.BlendFunc(GL_ZERO, GL_CONSTANT_COLOR); gl.Enable(GL_BLEND); deAPoco(pClaridad.usar().tex("tFoto", mitad.t), foto, descanso, r); gl.Disable(GL_BLEND);
        soltar(q); return r;
    }
    // Una bandada, si es de día o casi: una V acostada en el aire, con la punta adelante, y todas mirando para donde van. Lejos se ven a contraluz.
    void aves(uint64_t semilla) {
        constexpr double SolMin = -5, Seguido = .6, CadaRato = 600, Atras = 1.5, AlLado = 1.7; // con el sol más abajo no se ven; en cuántas fotos hay; cada diez minutos, otra bandada; y cuántas alas entre una y otra
        Azar al{std::mt19937_64(semilla * 31 + uint64_t(h.cuando / CadaRato))};
        if (dato("aves", h.altoSol > SolMin && al(0, 1) < Seguido ? 1 : 0) <= 0) return;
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
            const V p = centro + adelante * ((n / 4. - k) * Atras + al(-.3, .3)) + costado * (lado * k * AlLado + al(-.25, .25)) + arriba * al(-.3, .3), q = enPuntos(p);
            const double codo = .05 + .17 * std::sin(aleteo);
            b.push_back({f(q.x), f(q.y), f(lejos / std::sqrt(punto(p, p))), 0, f(codo), f(codo + .30 * std::sin(aleteo - .9)), 0, 0});
        }
        const double sobra = double(std::ranges::max(b, {}, [](const auto &q) { return q[1]; })[1]) - H * .95; if (sobra > 0) for (auto &q : b) q[1] -= f(sobra); // que entre entera
        const V a = eje(adelante), c = eje(costado), u = eje(arriba); const double g = .035 / expone;
        pAves.usar().con("tam", W, H).con("color", V{g, g * .95, g}).con("adelante", a.x, a.y).con("costado", c.x, c.y).con("arriba", u.x, u.y).con("uno", std::hypot(u.x, u.y)); dibujarPuntos(b, foto, false);
    }
    // Las gotas o los copos que pasan cerca.
    void caen() {
        if (l.cae.fuerza <= 0) return;
        const double devuelve = l.cae.nieve ? 5 : 2.6; // cuánta luz junta una gota, que mira para todos lados, o un copo, que es blanco: respecto del gris medio de la foto
        Pasada p(dir, "caida"); gl.BlendFuncSeparate(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ZERO, GL_ONE); gl.Enable(GL_BLEND);
        deAPoco(p.usar().con("tam", W, H).con("zoom", Zoom).con("cuantas", l.cae.cuantas()).con("baja", l.cae.baja()).con("minimo", l.cae.minimo()).con("cruza", VientoCae * Sopla[0]).con("claro", GrisMedio * devuelve / expone).entero("nieva", l.cae.nieve), foto, descanso); gl.Disable(GL_BLEND); p.soltar();
    }
    // El resplandor, en varios tamaños, y a los colores de la pantalla.
    Tela revelar() {
        std::vector<Tela> chicos; Tela antes = foto; const auto pasar = [&](const Tela &de, const Tela &a, double agranda, double tope) { pChico.usar().tex("tFoto", de.t).con("agranda", agranda).con("tope", tope).con("px", 1. / de.w, 1. / de.h).en(a); };
        for (int i = 1; i <= 6; ++i) { const Tela x = tela(std::max(2, W >> i), std::max(2, H >> i), GL_RGBA16F); pasar(antes, x, 0, i > 1 ? 0 : 1.5 / expone); chicos.push_back(x); antes = x; }
        gl.BlendFunc(GL_ONE, GL_ONE);
        for (size_t i = 5; i > 0; --i) { gl.Enable(GL_BLEND); pasar(chicos[i], chicos[i - 1], dato("resplandor", .25), 0); gl.Disable(GL_BLEND); }
        const Tela fin = tela(W, H, GL_RGBA8);
        pFinal.usar().tex("tFoto", foto.t).tex("tBrillo", chicos[0].t).con("expone", expone).con("satura", entre(h.altoSol, satura)).con("blanco", V{1, 1, 1} + TinteNoche * h.noche).en(fin);
        return fin;
    }
    // Con la foto sacada, el lugar ya no hace falta: lo que sigue lleva su propia memoria.
    void soltarPasadas() const { for (const Pasada *p : {&pPasa, &pRebote, &pCielo, &pTierra, &pBosque, &pRuido, &pMide, &pSombra, &pNube, &pTecho}) p->soltar(); } // las que en la foto ya no hacen falta
    void soltarLugar() { plantas->soltar(); for (const Tela &q : {tTierra, tBosque, tSombra, tNube, tTecho, tTecho2}) soltar(q); }
    void guardar(const Tela &fin, const std::string &sale) const {
        imagen::Puntos px(size_t(W) * size_t(H) * 4); gl.BindFramebuffer(GL_FRAMEBUFFER, fin.f); gl.ReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px.data());
        if (const GLenum e = gl.GetError()) mal("la placa se quejó: " + std::to_string(e));
        imagen::guardar(px, W, H, sale);
    }

  public:
    Pintor(const Datos &d, const Lugar &lugar, const Hora &hora, std::string dibujos) : dato(d), l(lugar), h(hora), dir(std::move(dibujos)) {
        if (muestras < 1 || muestras > MuestrasMax) mal("muestras que no van");
        gl.PixelStorei(GL_UNPACK_ALIGNMENT, 1); gl.PixelStorei(GL_PACK_ALIGNMENT, 1);
    }
    void pintar(const std::string &sale, const std::vector<Linea> &lineas, uint64_t semilla) {
        const bool dice = dato("tiempos", 0) > 0; auto antes = Reloj::now(); // tiempos=1: en qué se va el tiempo
        const auto paso = [&](const char *n) { if (!dice) return; gl.Finish(); const auto t = Reloj::now(); std::fprintf(stderr, "%-12s %7.1f ms\n", n, std::chrono::duration<double, std::milli>(t - antes).count()); antes = t; };
        std::future<erosion::Alturas> lluvia = llover(); paso("relieve");
        ruidoDeNubes(); mapaDeLuna(); paso("ruido");
        plantas.emplace(dir, W, H, l.c.a, l.c.b, l.forma != Mar); paso("plantas"); pEscena.emplace(dir, "escena", "", l.cae.fuerza > 0 ? "#define CAE\n" : ""); paso("sombreador"); // después de los árboles: juntos piden 30 MB más
        tierra(std::move(lluvia)); paso("lluvia"); tablas(); sombras(); paso("sombras"); medirLuz(); estrellas(lineas); paso("luz");
        soltarPasadas(); sacarFoto(); paso("foto"); aves(semilla); caen(); soltarLugar(); const Tela fin = revelar(); paso("revelar"); guardar(fin, sale); paso("guardar");
    }
    std::string nombre() const { return reinterpret_cast<const char *>(gl.GetString(GL_RENDERER)); }
};

void dibujar(const std::string &sale, const std::string &dir, const Datos &dato) {
    for (const char *n : {"ancho", "alto"}) if (const double x = dato(n, 1080); x < 16 || x > 8192) mal("medidas que no van");
    const auto semilla = uint64_t(dato("semilla", 1)); const std::vector<Linea> lineas = constelaciones(dir + "/../datos/constelaciones.txt");
    const Lugar l(semilla, dato); const Hora h(dato("cuando", double(std::time(nullptr))), dato("lat", -34.6), dato("lon", -58.4), l, lineas, dato);
    Pintor p(dato, l, h, dir); p.pintar(sale, lineas, semilla);
    std::printf("lugar=%d clima=%d nubes=%d sol=%.1f luna=%.1f llena=%.2f rumbo=%.0f placa=%s\n", l.forma, l.clima, l.nubes, h.altoSol, h.altoLuna, h.a.llena, h.rumbo, p.nombre().c_str());
}
}

int main(int n, char **v) {
#ifdef M_MMAP_THRESHOLD
    mallopt(M_MMAP_THRESHOLD, 1 << 20); // lo de más de 1 MB vuelve al sistema apenas se suelta: si no, la lluvia se queda con 30 MB
#endif
    if (n < 2) { std::puts("horyzon-fondo SALIDA.jpg|.ppm [ancho= alto= lat= lon= cuando= semilla= lugar=0..11 clima=0..6 nubes=0..3 aves= erosion= muestras= luz= placa= descanso= ...]"); return 1; }
    try {
        Datos d;
        for (int i = 2; i < n; ++i) { const std::string s = v[i]; const size_t k = s.find('='); if (k == std::string::npos) mal("no entiendo " + s); d.v[s.substr(0, k)] = std::stod(s.substr(k + 1)); }
        const char *dir = std::getenv("HORYZON_DIBUJO");
        dibujar(v[1], dir ? dir : (std::filesystem::canonical("/proc/self/exe").parent_path().parent_path() / "fondo/dibujo").string(), d);
        return 0;
    } catch (const SinPlaca &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 77;
    } catch (const std::exception &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 1; }
}
