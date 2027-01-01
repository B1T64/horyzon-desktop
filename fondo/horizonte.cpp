// SPDX-License-Identifier: GPL-3.0-only
// Dibuja el fondo de Horyzon con la placa de video: un horizonte distinto para cada semilla, con el cielo de verdad de esa hora y ese lugar.
// Sin ventana. Va de a pedacitos y con descansos, para que el escritorio no lo note.
#include "astros.hpp"
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <dlfcn.h>
#include <filesystem>
#include <fstream>
#include <map>
#include <random>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {
using namespace astros;
using Reloj = std::chrono::steady_clock;

// ---- La placa. Se carga al usarla: compilar no pide nada, y si no hay, se avisa y listo.
#define FUNCIONES(X) X(ActiveTexture) X(AttachShader) X(BindBuffer) X(BindFramebuffer) X(BindTexture) X(BindVertexArray) X(BlendFunc) X(BufferData) X(CheckFramebufferStatus) X(Clear) X(ClearColor) \
    X(CompileShader) X(CreateProgram) X(CreateShader) X(DeleteTextures) X(Disable) X(DrawArrays) X(DrawArraysInstanced) X(Enable) X(EnableVertexAttribArray) X(Finish) X(FramebufferTexture2D) X(FramebufferTextureLayer) \
    X(GenBuffers) X(GenFramebuffers) X(GenTextures) X(GenVertexArrays) X(GetError) X(GetProgramInfoLog) X(GetProgramiv) X(GetShaderInfoLog) X(GetShaderiv) X(GetString) X(GetUniformLocation) X(LinkProgram) X(PixelStorei) X(ReadPixels) \
    X(Scissor) X(ShaderSource) X(GenerateMipmap) X(TexImage2D) X(TexParameteri) X(TexStorage2D) X(TexStorage3D) X(Uniform1f) X(Uniform1i) X(Uniform2f) X(Uniform3f) X(UniformMatrix3fv) X(UseProgram) X(VertexAttribDivisor) X(VertexAttribPointer) X(Viewport)
#define DECLARAR(n) decltype(&::gl##n) n;
struct GL { FUNCIONES(DECLARAR) } gl;

struct SinPlaca : std::runtime_error { using std::runtime_error::runtime_error; };
[[noreturn]] void mal(const std::string &q) { throw std::runtime_error(q); }

struct Placa {
    void *lib;
    // Mejor una que no esté mostrando la pantalla, así ni se nota; y una dormida queda para el final: despertarla gasta batería.
    static int orden(const char *nodo) {
        if (!nodo) return 9; // sin nodo: dibuja el procesador
        const std::filesystem::path p = "/sys/class/drm/" + std::filesystem::path(nodo).filename().string();
        const auto dice = [](const std::filesystem::path &f) { std::string s; std::ifstream(f) >> s; return s; };
        int o = dice(p / "device/power/runtime_status") == "suspended" ? 2 : 0; std::error_code e;
        for (const auto &x : std::filesystem::directory_iterator(p, e)) if (dice(x.path() / "status") == "connected") return o + 1;
        return o;
    }
    Placa(int cual, bool programa) : lib(dlopen("libEGL.so.1", RTLD_NOW | RTLD_LOCAL)) {
        if (!lib) throw SinPlaca("no hay EGL");
        const auto de = [&]<class F>(F *, const char *n) { return reinterpret_cast<F *>(dlsym(lib, n)); };
#define EGL(n) const auto n = de(static_cast<decltype(&::n)>(nullptr), #n)
        EGL(eglGetProcAddress); EGL(eglInitialize); EGL(eglBindAPI); EGL(eglChooseConfig); EGL(eglCreateContext); EGL(eglMakeCurrent); EGL(eglTerminate); EGL(eglGetDisplay);
#undef EGL
        const auto pedir = [&]<class F>(F &f, const char *n) { f = reinterpret_cast<F>(eglGetProcAddress(n)); return f != nullptr; };
        PFNEGLQUERYDEVICESEXTPROC placas = nullptr; PFNEGLGETPLATFORMDISPLAYEXTPROC pantalla = nullptr;
        std::vector<EGLDisplay> d;
        if (pedir(placas, "eglQueryDevicesEXT") && pedir(pantalla, "eglGetPlatformDisplayEXT")) {
            std::array<EGLDeviceEXT, 16> p{}; EGLint n = 0;
            placas(EGLint(p.size()), p.data(), &n);
            PFNEGLQUERYDEVICESTRINGEXTPROC dato = nullptr; pedir(dato, "eglQueryDeviceStringEXT");
            std::vector<std::pair<int, EGLDeviceEXT>> v;
            for (int i = 0; i < n; ++i) { const int o = orden(dato ? dato(p[size_t(i)], EGL_DRM_DEVICE_FILE_EXT) : nullptr); if (cual < 0 ? programa == (o == 9) : cual == i) v.emplace_back(o, p[size_t(i)]); }
            std::ranges::stable_sort(v, {}, &std::pair<int, EGLDeviceEXT>::first);
            for (const auto &x : v) d.push_back(pantalla(EGL_PLATFORM_DEVICE_EXT, x.second, nullptr));
        } else d.push_back(eglGetDisplay(EGL_DEFAULT_DISPLAY));
        for (EGLDisplay x : d) {
            if (x == EGL_NO_DISPLAY || !eglInitialize(x, nullptr, nullptr)) continue;
            eglBindAPI(EGL_OPENGL_ES_API);
            const std::array<EGLint, 3> pido{EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_NONE};
            EGLConfig c = nullptr; EGLint n = 0;
            eglChooseConfig(x, pido.data(), &c, 1, &n);
            // Prioridad baja: primero el escritorio.
            for (const bool baja : {true, false}) {
                const std::array<EGLint, 5> como{EGL_CONTEXT_CLIENT_VERSION, 3, baja ? EGL_CONTEXT_PRIORITY_LEVEL_IMG : EGL_NONE, EGL_CONTEXT_PRIORITY_LOW_IMG, EGL_NONE};
                const EGLContext k = eglCreateContext(x, n ? c : nullptr, EGL_NO_CONTEXT, como.data());
                if (k == EGL_NO_CONTEXT || !eglMakeCurrent(x, EGL_NO_SURFACE, EGL_NO_SURFACE, k)) continue;
#define CARGAR(n) if (!pedir(gl.n, "gl" #n)) mal("falta gl" #n);
                FUNCIONES(CARGAR)
                return;
            }
            eglTerminate(x);
        }
        throw SinPlaca("ninguna placa sirve");
    }
};

struct Tela { GLuint t = 0, f = 0; int w = 0, h = 0; };
Tela tela(int w, int h, GLenum como, GLint filtro = GL_LINEAR, GLint borde = GL_CLAMP_TO_EDGE) {
    Tela x{0, 0, w, h};
    gl.GenTextures(1, &x.t); gl.BindTexture(GL_TEXTURE_2D, x.t); gl.TexStorage2D(GL_TEXTURE_2D, 1, como, w, h);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filtro); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filtro);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, borde); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    gl.GenFramebuffers(1, &x.f); gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, x.t, 0);
    if (gl.CheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) mal("la placa no dibuja con decimales");
    gl.ClearColor(0, 0, 0, 0); gl.Clear(GL_COLOR_BUFFER_BIT);
    return x;
}

class Pasada {
    GLuint p_;
    int unidad_ = 0;
    static std::string leer(const std::string &r) { std::ifstream f(r); if (!f) mal("falta " + r); std::stringstream s; s << f.rdbuf(); return s.str(); }
    static GLuint parte(GLenum tipo, const std::string &s, const std::string &n) {
        const GLuint x = gl.CreateShader(tipo); const char *c = s.c_str(); GLint bien = 0;
        gl.ShaderSource(x, 1, &c, nullptr); gl.CompileShader(x); gl.GetShaderiv(x, GL_COMPILE_STATUS, &bien);
        if (!bien) { GLsizei l = 0; std::string e(4000, '\0'); gl.GetShaderInfoLog(x, 4000, &l, e.data()); mal(n + ": " + e.substr(0, size_t(l))); }
        return x;
    }
    GLint donde(const char *n) const { return gl.GetUniformLocation(p_, n); }
  public:
    Pasada(const std::string &dir, const std::string &n, const std::string &vert = "") : p_(gl.CreateProgram()) {
        const std::string v = "#version 300 es\n", c = v + leer(dir + "/comun.glsl");
        gl.AttachShader(p_, parte(GL_VERTEX_SHADER, vert.empty() ? v + "out vec2 uv; void main() { uv = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.; gl_Position = vec4(uv * 2. - 1., 0, 1); }" : v + "precision highp float;\n" + leer(dir + "/" + vert), n + " (puntas)"));
        gl.AttachShader(p_, parte(GL_FRAGMENT_SHADER, c + leer(dir + "/" + n + ".glsl"), n));
        gl.LinkProgram(p_); GLint bien = 0; gl.GetProgramiv(p_, GL_LINK_STATUS, &bien);
        if (!bien) { GLsizei l = 0; std::string e(4000, '\0'); gl.GetProgramInfoLog(p_, 4000, &l, e.data()); mal(n + ": " + e.substr(0, size_t(l))); }
        gl.UseProgram(p_);
    }
    Pasada &usar() { gl.UseProgram(p_); unidad_ = 0; return *this; }
    Pasada &con(const char *n, double a) { gl.Uniform1f(donde(n), float(a)); return *this; }
    Pasada &entero(const char *n, int a) { gl.Uniform1i(donde(n), a); return *this; }
    Pasada &con(const char *n, double a, double b) { gl.Uniform2f(donde(n), float(a), float(b)); return *this; }
    Pasada &con(const char *n, const V &a) { gl.Uniform3f(donde(n), float(a.x), float(a.y), float(a.z)); return *this; }
    Pasada &con(const char *n, const Mirada &m) { const std::array<float, 9> a{float(m.x.x), float(m.y.x), float(m.z.x), float(m.x.y), float(m.y.y), float(m.z.y), float(m.x.z), float(m.y.z), float(m.z.z)}; gl.UniformMatrix3fv(donde(n), 1, GL_FALSE, a.data()); return *this; }
    Pasada &tex(const char *n, GLuint t, GLenum tipo = GL_TEXTURE_2D) { gl.ActiveTexture(GLenum(GL_TEXTURE0 + unidad_)); gl.BindTexture(tipo, t); gl.Uniform1i(donde(n), unidad_++); return *this; }
    void en(const Tela &x) const { gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.Viewport(0, 0, x.w, x.h); gl.DrawArrays(GL_TRIANGLES, 0, 3); }
};

// Dibuja de a franjas que tardan unos milisegundos, y entre una y otra deja pasar al escritorio.
void deAPoco(const Pasada &p, const Tela &x, double descanso) {
    static int alto = 8;
    gl.Enable(GL_SCISSOR_TEST);
    const int ancho = std::max(64, x.w / 4);
    for (int y = 0; y < x.h;) {
        const int h = std::min(alto, x.h - y); double peor = 0;
        for (int i = 0; i < x.w; i += ancho) {
            const auto t = Reloj::now(); gl.Scissor(i, y, ancho, h); p.en(x); gl.Finish();
            const std::chrono::duration<double> d = Reloj::now() - t; peor = std::max(peor, d.count());
            if (descanso > 0) std::this_thread::sleep_for(d * descanso);
        }
        y += h; alto = std::clamp(peor > .006 ? alto / 2 : peor < .002 ? alto * 2 : alto, 2, 256);
    }
    gl.Disable(GL_SCISSOR_TEST);
}

using Puntos = std::vector<std::array<float, 8>>;
void dibujarPuntos(const Puntos &p, const Tela &x, bool sumar) {
    if (p.empty()) return;
    GLuint b = 0, a = 0; gl.GenVertexArrays(1, &a); gl.BindVertexArray(a); gl.GenBuffers(1, &b); gl.BindBuffer(GL_ARRAY_BUFFER, b);
    gl.BufferData(GL_ARRAY_BUFFER, GLsizeiptr(p.size() * sizeof p[0]), p.data(), GL_STATIC_DRAW);
    for (GLuint i = 0; i < 2; ++i) { gl.EnableVertexAttribArray(i); gl.VertexAttribPointer(i, 4, GL_FLOAT, GL_FALSE, 32, reinterpret_cast<const void *>(uintptr_t(i * 16))); gl.VertexAttribDivisor(i, 1); }
    gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.Viewport(0, 0, x.w, x.h); gl.Enable(GL_BLEND); gl.BlendFunc(GL_ONE, sumar ? GL_ONE : GL_ONE_MINUS_SRC_ALPHA);
    gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, GLsizei(p.size())); gl.Disable(GL_BLEND); gl.BindVertexArray(0);
}
float f(double x) { return float(x); }

V colorEstrella(double bv) { // de azul a naranja, según su temperatura
    const double t = 4600 * (1 / (.92 * bv + 1.7) + 1 / (.92 * bv + .62)), k = std::clamp((t - 2900) / 7500, 0., 1.);
    return V{1.25, .82, .52} * std::max(0., 1 - 2 * k) + V{1, .97, .92} * (1 - std::abs(2 * k - 1)) + V{.68, .82, 1.25} * std::max(0., 2 * k - 1);
}
double entre(double x, std::initializer_list<std::pair<double, double>> l) { // une puntos con rectas
    auto a = l.begin(); if (x <= a->first) return a->second;
    for (auto b = a + 1; b != l.end(); a = b++) if (x < b->first) return std::lerp(a->second, b->second, (x - a->first) / (b->first - a->first));
    return a->second;
}

int dibujar(const std::string &sale, const std::string &dir, std::map<std::string, double> v) {
    const auto dato = [&](const char *n, double x) { const auto i = v.find(n); return i == v.end() ? x : i->second; };
    const int W = int(dato("ancho", 1920)), H = int(dato("alto", 1080)), muestras = int(dato("muestras", 16));
    if (W < 16 || H < 16 || W > 8192 || H > 8192 || muestras < 1 || muestras > 512) mal("medidas que no van");
    const int mapa = std::clamp(int(dato("mapa", 4096)), 64, 8192); const double lat = dato("lat", -34.6), lon = dato("lon", -58.4), cuando = dato("cuando", double(std::time(nullptr))), descanso = dato("descanso", 1);
    const auto semilla = uint64_t(dato("semilla", 1));
    std::mt19937_64 azar(semilla * 7919 + 13);
    const auto al = [&](double a, double b) { return a + (b - a) * double(azar() >> 11) * 0x1p-53; }; // las distribuciones de la biblioteca cambian según el compilador

    // ---- Qué toca: el orden de los sorteos no puede depender de la hora, o el lugar cambiaría durante el día.
    const double sLugar = al(0, 1), sNubes = al(0, 1), sCubre = al(0, 1), sCostado = al(0, 1) < .5 ? -1 : 1, sCorre = al(14, 30), sBruma = al(1, 2.4), sNieve = al(.75, 1.7), sNiebla = al(0, 1), sRumbo = al(0, 360), sCirros = al(0, 1);
    const double corre = std::fmod(cuando, 86400) / 3600 * 4; // el viento, en km: las nubes cambian a lo largo del día
    const double sx = al(-400, 400), sy = al(-400, 400), sOjo = al(.12, .5);
    const int lugar = int(dato("lugar", sLugar < .16 ? 0 : sLugar < .38 ? 1 : sLugar < .64 ? 2 : sLugar < .82 ? 3 : 4)); // mar, islas, lago, costa, sierras
    const int tipo = int(dato("nubes", sNubes < .22 ? 0 : sNubes < .62 ? 1 : sNubes < .90 ? 2 : 3)); // despejado, pocas, muchas, manto
    const double cubre = tipo == 0 ? 0 : tipo == 1 ? .30 + .10 * sCubre : tipo == 2 ? .44 + .10 * sCubre : .50 + .08 * sCubre;

    const Astros a(cuando, lon);
    const Mirada norte(a.sideral, lat, 0);
    const double altoSol = altura(norte(a.sol)), altoLuna = altura(norte(a.luna));
    std::ifstream fe(dir + "/../datos/estrellas.txt"), fc(dir + "/../datos/constelaciones.txt");
    struct Linea { std::string id; int rango; std::vector<V> p; };
    std::vector<Linea> lineas;
    for (std::string l; std::getline(fc, l);) { std::istringstream s(l); Linea x; s >> x.id >> x.rango; for (double r, d; s >> r >> d;) x.p.push_back(de(r, d)); lineas.push_back(std::move(x)); }
    static const std::map<std::string, double> gustos{{"Ori", 3}, {"Sco", 3}, {"UMa", 2.4}, {"Cru", 2.6}, {"Cen", 2}, {"Cyg", 2}, {"Leo", 1.8}, {"Tau", 1.9}, {"CMa", 1.7}, {"Cas", 1.8}, {"Peg", 1.5}, {"Gem", 1.6}, {"Sgr", 2.2}};
    // Hacia dónde mira: al sol; de noche, a la luna, a la Vía Láctea o a la constelación más linda que haya.
    double mira = sRumbo;
    const V centro = de(266.405, -28.936), polo = de(192.859, 27.128);
    if (altoSol > -10) mira = rumbo(norte(a.sol)) - sCostado * sCorre;
    else if (altoLuna > 4 && altoLuna < 33 && a.llena > .03) mira = rumbo(norte(a.luna)) - sCostado * sCorre;
    else {
        double mejor = 0; const double ac = altura(norte(centro));
        if (ac > 6 && ac < 40) { mejor = 2; mira = rumbo(norte(centro)); }
        for (const auto &[id, gusto] : gustos) {
            V m; double bajo = 90; for (const Linea &l : lineas) if (l.id == id) for (const V p : l.p) { m = m + p; bajo = std::min(bajo, altura(norte(p))); }
            if (bajo > 90 || punto(m, m) == 0) continue;
            const double h = altura(norte(unidad(m))), g = bajo > 1 && h < 34 ? gusto : 0; if (g > mejor) { mejor = g; mira = rumbo(norte(unidad(m))) + sCostado * 8; }
        }
    }
    mira = dato("rumbo", mira);
    const Mirada camara(a.sideral, lat, mira);
    const V sol = camara(a.sol), luna = camara(a.luna);
    const double lunaE = altoLuna > -1 ? 5e-6 * std::pow(a.llena, 1.6) : 0, noche = entre(altoSol, {{-15, 1}, {-5, 0}});
    const bool mandaSol = altoSol > -7;

    // ---- Tablas y formas
    const Placa placa(int(dato("placa", -1)), dato("programa", 0) > 0);
    const std::string nombre = reinterpret_cast<const char *>(gl.GetString(GL_RENDERER));
    GLuint va = 0; gl.GenVertexArrays(1, &va); gl.BindVertexArray(0);
    const double bruma = dato("bruma", sBruma), zoom = .92, horizonte = lugar == 4 ? .46 : .34, lado = 64;
    const double sole = 20 * std::pow(10, entre(altoSol, {{-18, 4.3}, {-6, 1.5}, {0, 0}}));
    const auto comun = [&](Pasada &p) -> Pasada & { return p.usar().con("sol", sol).con("luna", luna).con("lunaE", lunaE).con("bruma", bruma).con("SOLE", sole); };
    const Tela tPasa = tela(512, 128, GL_RGBA16F), tRebote = tela(64, 32, GL_RGBA16F), tCielo = tela(720, 400, GL_RGBA16F, GL_LINEAR, GL_REPEAT), tTierra = tela(lugar ? mapa : 4, lugar ? mapa : 4, GL_R32F);
    Pasada pPasa(dir, "pasa"), pRebote(dir, "rebote"), pCielo(dir, "cielo"), pTierra(dir, "tierra"), pRuido(dir, "ruido3"), pEscena(dir, "escena"), pPuntos(dir, "puntos", "puntos.vert.glsl"), pAves(dir, "aves", "aves.vert.glsl"), pChico(dir, "chico"), pMide(dir, "mide"), pFinal(dir, "final");
    if (lugar) { pTierra.usar().con("lado", lado).entero("lugar", lugar).con("sitio", sx, sy).con("abra", sCostado * std::tan(sCorre * grado)); deAPoco(pTierra, tTierra, descanso); }
    double ojo = lugar == 3 ? .075 : lugar == 2 ? .03 : .014; // en la costa, desde un acantilado
    if (lugar == 4) { // arriba de lo que haya cerca
        std::vector<float> q(size_t(mapa) * size_t(mapa) / 50); gl.BindFramebuffer(GL_FRAMEBUFFER, tTierra.f); gl.ReadPixels(mapa * 451 / 1000, 0, mapa * 98 / 1000, mapa * 49 / 1000, GL_RGBA, GL_FLOAT, q.data());
        double h = 0; for (size_t i = 0; i < q.size(); i += 4) h = std::max(h, double(q[i])); ojo = h + sOjo;
    }
    comun(pPasa).en(tPasa);
    comun(pRebote).tex("tPasa", tPasa.t).en(tRebote);
    comun(pCielo).tex("tPasa", tPasa.t).tex("tRebote", tRebote.t).con("ojo", ojo); deAPoco(pCielo, tCielo, descanso);
    constexpr double lunaR = .027; constexpr int N = 128; GLuint ruido = 0, fr = 0;
    gl.GenTextures(1, &ruido); gl.BindTexture(GL_TEXTURE_3D, ruido); gl.TexStorage3D(GL_TEXTURE_3D, 1, GL_RGBA8, N, N, N);
    for (const GLenum q : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T, GL_TEXTURE_WRAP_R}) gl.TexParameteri(GL_TEXTURE_3D, q, GL_REPEAT);
    gl.TexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MIN_FILTER, GL_LINEAR); gl.TexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    gl.GenFramebuffers(1, &fr); gl.BindFramebuffer(GL_FRAMEBUFFER, fr); pRuido.usar();
    for (int z = 0; z < N; ++z) { gl.BindFramebuffer(GL_FRAMEBUFFER, fr); gl.FramebufferTextureLayer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, ruido, 0, z); pRuido.con("capa", (z + .5) / N).en({ruido, fr, N, N}); if (z % 8 == 7) gl.Finish(); }

    GLuint tLuna = 0;
    { std::ifstream i(dir + "/../datos/luna.pgm", std::ios::binary); std::string t; int w = 0, h = 0, m = 0; i >> t >> w >> h >> m; i.get(); std::vector<char> q(w > 0 && w <= 4096 && h > 0 && h <= 4096 ? size_t(w) * size_t(h) : 0);
      if (t != "P5" || q.empty() || !i.read(q.data(), std::streamsize(q.size()))) mal("falta el mapa de la luna");
      gl.GenTextures(1, &tLuna); gl.BindTexture(GL_TEXTURE_2D, tLuna); gl.PixelStorei(GL_UNPACK_ALIGNMENT, 1); gl.TexImage2D(GL_TEXTURE_2D, 0, GL_R8, w, h, 0, GL_RED, GL_UNSIGNED_BYTE, q.data()); gl.GenerateMipmap(GL_TEXTURE_2D);
      gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE); }
    const Tela tNada = tela(4, 4, GL_RGBA16F);
    const auto escena = [&](const Tela &estrellas, const Tela &x, double expone, int pasadas) -> Pasada & {
        return comun(pEscena).tex("tPasa", tPasa.t).tex("tCielo", tCielo.t).tex("tTierra", tTierra.t).tex("tRuido", ruido, GL_TEXTURE_3D).tex("tEstrellas", estrellas.t).tex("tLuna", tLuna)
            .con("tam", x.w, x.h).con("zoom", zoom).con("horizonte", horizonte).con("ojo", ojo).con("pasadas", pasadas).con("lado", lado).con("maxTierra", lugar == 4 ? 2.3 : 3.2).con("nieve", dato("nieve", sNieve + (lugar == 4 ? .5 : 0)))
            .con("niebla", dato("niebla", lugar == 4 ? .04 + .12 * sNiebla : lugar == 2 && sNiebla > .5 ? .06 * sNiebla : 0)).entero("lugar", lugar).con("sitio", sx, sy).con("viento", sx * .3 + corre, sy * .3 + corre * .4)
            .con("cubre", cubre * (1 - .22 * noche)).con("base", tipo == 3 ? 1.5 : 1.3).con("alto", tipo == 1 ? 1.5 : tipo == 2 ? 2.4 : .8).con("cirros", dato("cirros", tipo == 3 ? 0 : tipo == 0 ? .5 + .5 * sCirros : sCirros > .4 ? sCirros * .8 : 0))
            .con("luz", mandaSol ? sol : luna).con("luzE", mandaSol ? 1 : lunaE).con("polo", camara(polo)).con("centro", camara(centro)).con("lactea", expone > 0 ? .40 * noche * (1 - .7 * (altoLuna > 0 ? a.llena : 0)) / expone : 0)
            .con("halos", expone > 0 ? .9 / expone : 0, a.llena).con("arriba", tipo == 1 ? 3 : 1, tipo == 1 ? 12 : tipo == 2 ? 9 : 4).con("solR", .0085).con("lunaR", lunaR).con("lunaArriba", camara({0, 0, 1})).con("ceniza", .035 * (1 - a.llena)).con("lunaB", expone > 0 ? entre(altoSol, {{-12, 3.4}, {-3, 2.2}, {8, 1.0}}) / expone : 0);
    };
    // Primero una miniatura, para saber cuánta luz hay: la foto se acomoda sola, como un ojo, pero de noche no aclara tanto.
    const Tela mini = tela(192, 108, GL_RGBA16F), medida = tela(128, 72, GL_RGBA16F);
    escena(tNada, mini, 0, 1).en(mini); std::vector<float> chica(size_t(mini.w * mini.h * 4)); gl.ReadPixels(0, 0, mini.w, mini.h, GL_RGBA, GL_FLOAT, chica.data()); pMide.usar().tex("tFoto", mini.t).en(medida);
    std::vector<float> m(size_t(128 * 72 * 4)); gl.PixelStorei(GL_PACK_ALIGNMENT, 1); gl.ReadPixels(0, 0, 128, 72, GL_RGBA, GL_FLOAT, m.data());
    double suma = 0; std::vector<float> l; for (size_t i = 0; i < m.size(); i += 4) { suma += double(m[i]); l.push_back(m[i]); }
    std::ranges::nth_element(l, l.end() - std::ssize(l) / 64); const double fuerte = std::exp(double(l[l.size() - l.size() / 64])); // lo más claro, sin contar el sol
    const double tope = entre(altoSol, {{-12, .8}, {-2, 1.6}}), expone = dato("luz", 1) * std::min(tope / fuerte, .15 * entre(altoSol, {{-18, .34}, {-9, .5}, {-5, .95}, {-2, 1.15}, {1.2, 1.15}, {7, 1.4}, {38, 2.0}}) / std::exp(suma / (128 * 72)));

    // ---- Estrellas de verdad, y las líneas de las constelaciones, apenas
    const Tela tEstrellas = tela(W, H, GL_RGBA16F, GL_NEAREST);
    if (noche > 0) {
        // Líneas, solo en las tres constelaciones más conocidas que entran enteras y sin nada adelante: cortadas no se reconocen y ensucian.
        std::map<std::string, double> va;
        for (const Linea &l : lineas) { double &g = va.try_emplace(l.id, gustos.contains(l.id) ? gustos.at(l.id) : l.rango == 1 ? 1 : .3).first->second; for (const V e : l.p) { const V c = camara(e); const double x = 2 * c.x / (1 + c.z) * zoom, y = 2 * c.y / (1 + c.z) * zoom + horizonte; if (c.z < .1 || c.y < .09 || y > .97 || std::abs(x) > .48 * W / H) g = 0; }
            for (size_t i = 1; g > 0 && i < l.p.size(); ++i) for (int j = 0; j <= 6; ++j) { const V c = camara(unidad(l.p[i - 1] * (1 - j / 6.) + l.p[i] * (j / 6.))); const double x = 2 * c.x / (1 + c.z) * zoom * H / W + .5, y = 2 * c.y / (1 + c.z) * zoom + horizonte;
                if (chica[size_t(std::clamp(int(y * mini.h), 0, mini.h - 1) * mini.w + std::clamp(int(x * mini.w), 0, mini.w - 1)) * 4 + 3] < .6F) { g = 0; break; } } }
        std::vector<std::pair<double, std::string>> mejores; for (const auto &[id, g] : va) if (g > 0) mejores.emplace_back(-g, id);
        std::ranges::sort(mejores); mejores.resize(std::min<size_t>(3, mejores.size()));
        // Las estrellas que unen se ven siempre, aunque sean débiles: una línea que termina en la nada no se entiende.
        const auto elegida = [&](const Linea &l) { return std::ranges::any_of(mejores, [&](const auto &m2) { return m2.second == l.id; }); };
        std::vector<V> puntas; for (const Linea &l : lineas) if (elegida(l)) puntas.insert(puntas.end(), l.p.begin(), l.p.end());
        Puntos p; const double k = noche * (1 - .45 * (altoLuna > 0 ? a.llena : 0)) / expone;
        for (double r, d, mag, bv; fe >> r >> d >> mag >> bv;) { const V x = de(r, d); if (std::ranges::any_of(puntas, [&](const V &e) { return punto(e, x) > .999997; })) mag = std::min(mag, 3.); const V c = colorEstrella(bv) * (k * 17 * std::pow(10, -.31 * mag)); p.push_back({f(x.x), f(x.y), f(x.z), f(1.15 + .75 * std::max(0., 3.2 - mag)), f(c.x), f(c.y), f(c.z), f(.012 + .03 * std::max(0., 2. - mag))}); }
        pPuntos.usar().con("ecuatorial", camara).con("tam", W, H).con("zoom", zoom).con("horizonte", horizonte).entero("lineas", 0); dibujarPuntos(p, tEstrellas, true);
        Puntos q; const double kl = dato("lineas", .15) * noche / expone;
        for (const Linea &l : lineas) if (elegida(l)) for (size_t i = 1; i < l.p.size(); ++i) q.push_back({f(l.p[i - 1].x), f(l.p[i - 1].y), f(l.p[i - 1].z), 0, f(l.p[i].x), f(l.p[i].y), f(l.p[i].z), f(kl)});
        pPuntos.entero("lineas", 1); dibujarPuntos(q, tEstrellas, true);
    }

    // ---- La foto
    const Tela foto = tela(W, H, GL_RGBA16F);
    Pasada &p = escena(tEstrellas, foto, expone, muestras);
    gl.BlendFunc(GL_ONE, GL_ONE);
    for (int i = 0; i < muestras; ++i) { p.con("vuelta", i); gl.Enable(GL_BLEND); deAPoco(p, foto, descanso); gl.Disable(GL_BLEND); }

    // Una bandada, si es de día o casi. Lejos se ven a contraluz.
    azar.seed(semilla * 31 + uint64_t(cuando / 600)); // van y vienen: cada diez minutos es otra bandada, o ninguna
    if (dato("aves", altoSol > -5 && al(0, 1) < .6 ? 1 : 0) > 0) {
        Puntos b; const int n = 7 + int(al(0, 15)); const double e = H / 1440. * al(9, 17), bx = al(.18, .8) * W, by = al(.56, .84) * H, va = (al(0, 1) < .5 ? -1 : 1), sube = al(-.15, .2), t1 = al(.30, .45), t2 = al(.35, .7);
        for (int i = 0; i < n; ++i) { // en V, con las filas desparejas
            const double lado2 = i % 2 ? 1 : -1, k = (i + 1) / 2 + al(-.18, .18), lej = 1 - .012 * k;
            b.push_back({f(bx - va * k * e * 3.0 + al(-.5, .5) * e), f(by + k * e * 2.6 * (lado2 > 0 ? t1 : -t2) - k * va * sube * e + al(-.35, .35) * e), f(e * lej * al(.9, 1.1)), 0, f(sube * va + al(-.12, .12)), f(al(-.7, 1)), f(va * al(.4, .8)), 0});
        }
        const double g = .035 / expone; pAves.usar().con("tam", W, H).con("color", V{g, g * .95, g}); dibujarPuntos(b, foto, false);
    }

    // ---- El resplandor, en varios tamaños, y a pantalla
    std::vector<Tela> chicos; const Tela *de2 = &foto;
    for (int i = 0; i < 6; ++i) { chicos.push_back(tela(std::max(2, W >> (i + 1)), std::max(2, H >> (i + 1)), GL_RGBA16F)); pChico.usar().tex("tFoto", de2->t).con("agranda", 0).con("tope", i ? 0 : 1.5 / expone).con("px", 1. / de2->w, 1. / de2->h).en(chicos.back()); de2 = &chicos.back(); if (i == 0) chicos.reserve(6); }
    gl.BlendFunc(GL_ONE, GL_ONE);
    for (size_t i = 5; i > 0; --i) { gl.Enable(GL_BLEND); pChico.usar().tex("tFoto", chicos[i].t).con("agranda", 1).con("tope", 0).con("px", 1. / chicos[i].w, 1. / chicos[i].h).en(chicos[i - 1]); gl.Disable(GL_BLEND); }
    const Tela fin = tela(W, H, GL_RGBA8);
    pFinal.usar().tex("tFoto", foto.t).tex("tBrillo", chicos[0].t).con("expone", expone).con("satura", entre(altoSol, {{-12, 1.05}, {0, 1.12}, {30, 1.15}})).con("blanco", V{1, 1, 1} + V{-.20, -.06, .16} * noche).en(fin);
    std::vector<unsigned char> px(size_t(W) * size_t(H) * 4); gl.ReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px.data());
    if (const GLenum e = gl.GetError()) mal("la placa se quejó: " + std::to_string(e));

    // Se escribe aparte y se cambia de nombre: nunca queda una imagen por la mitad.
    { std::ofstream o(sale + ".nuevo", std::ios::binary); o << "P6\n" << W << ' ' << H << "\n255\n"; std::vector<char> r(size_t(W) * 3);
      for (int y = H - 1; y >= 0; --y) { for (int x = 0; x < W; ++x) for (int i = 0; i < 3; ++i) r[size_t(x * 3 + i)] = char(px[(size_t(y) * size_t(W) + size_t(x)) * 4 + size_t(i)]); o.write(r.data(), std::streamsize(r.size())); }
      if (!o.flush()) mal("no se pudo escribir " + sale); }
    std::filesystem::rename(sale + ".nuevo", sale);
    std::printf("lugar=%d nubes=%d sol=%.1f luna=%.1f llena=%.2f rumbo=%.0f placa=%s\n", lugar, tipo, altoSol, altoLuna, a.llena, mira, nombre.c_str());
    return 0;
}
}

int main(int n, char **v) {
    if (n < 2) { std::puts("horyzon-fondo SALIDA.ppm [ancho= alto= lat= lon= cuando= semilla= lugar=0..4 nubes=0..3 aves= muestras= luz= placa= descanso= ...]"); return 1; }
    try {
        std::map<std::string, double> d;
        for (int i = 2; i < n; ++i) { const std::string s = v[i]; const size_t k = s.find('='); if (k == std::string::npos) mal("no entiendo " + s); d[s.substr(0, k)] = std::stod(s.substr(k + 1)); }
        const char *dir = std::getenv("HORYZON_DIBUJO");
        return dibujar(v[1], dir ? dir : (std::filesystem::canonical("/proc/self/exe").parent_path().parent_path() / "fondo/dibujo").string(), std::move(d));
    } catch (const SinPlaca &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 77;
    } catch (const std::exception &e) { std::fprintf(stderr, "horyzon-fondo: %s\n", e.what()); return 1; }
}
