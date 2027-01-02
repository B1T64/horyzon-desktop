// SPDX-License-Identifier: GPL-3.0-only
// La placa de video, sin ventana: elegirla, cargar los sombreadores y dibujar de a pedacitos, con descansos, para que el escritorio no lo note.
#pragma once
#include "astros.hpp"
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>
#include <algorithm>
#include <array>
#include <chrono>
#include <cstdint>
#include <dlfcn.h>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace placa {
using astros::Mirada, astros::V;
using Reloj = std::chrono::steady_clock;

// ---- La placa. Se carga al usarla: compilar no pide nada, y si no hay, se avisa y listo.
#define FUNCIONES(X) X(ActiveTexture) X(AttachShader) X(BindBuffer) X(BindFramebuffer) X(BindTexture) X(BindVertexArray) X(BlendColor) X(BlendFunc) X(BlendFuncSeparate) X(BufferData) X(CheckFramebufferStatus) X(Clear) X(ClearColor) \
    X(CompileShader) X(CreateProgram) X(CreateShader) X(DeleteFramebuffers) X(DeleteProgram) X(DeleteShader) X(DeleteTextures) X(Disable) X(DrawArrays) X(DrawBuffers) X(DrawArraysInstanced) X(Enable) X(EnableVertexAttribArray) X(Finish) X(FramebufferTexture2D) X(FramebufferTextureLayer) \
    X(GenBuffers) X(GenFramebuffers) X(GenTextures) X(GenVertexArrays) X(GetError) X(GetProgramInfoLog) X(GetProgramiv) X(GetShaderInfoLog) X(GetShaderiv) X(GetString) X(GetUniformLocation) X(LinkProgram) X(PixelStorei) X(ReadPixels) \
    X(Scissor) X(ShaderSource) X(GenerateMipmap) X(TexImage2D) X(TexParameteri) X(TexStorage2D) X(TexStorage3D) X(Uniform1f) X(Uniform1i) X(Uniform2f) X(Uniform3f) X(UniformMatrix3fv) X(UseProgram) X(VertexAttribDivisor) X(VertexAttribPointer) X(Viewport)
#define DECLARAR(n) decltype(&::gl##n) n;
struct GL { FUNCIONES(DECLARAR) };
inline GL gl;

struct SinPlaca : std::runtime_error { using std::runtime_error::runtime_error; };
[[noreturn]] inline void mal(const std::string &q) { throw std::runtime_error(q); }

// Lo que abre la placa, sin ventana. Igual que GL: se carga al usarlo.
#define DE_EGL(X) X(GetProcAddress) X(Initialize) X(BindAPI) X(ChooseConfig) X(CreateContext) X(MakeCurrent) X(Terminate) X(GetDisplay)
#define DECLARAR_EGL(n) decltype(&::egl##n) n = nullptr;

class Placa {
    void *lib;
    DE_EGL(DECLARAR_EGL)
    template <class F> bool pedir(F &f, const char *n) const { f = reinterpret_cast<F>(GetProcAddress(n)); return f != nullptr; }
    // Mejor una que no esté mostrando la pantalla, así ni se nota; y una dormida queda para el final: despertarla gasta batería.
    static constexpr int SinPlacaDeVideo = 9, Dormida = 2;
    static int orden(const char *nodo) {
        if (!nodo) return SinPlacaDeVideo; // sin nodo: dibuja el procesador
        const std::filesystem::path p = "/sys/class/drm/" + std::filesystem::path(nodo).filename().string();
        const auto dice = [](const std::filesystem::path &f) { std::string s; std::ifstream(f) >> s; return s; };
        int o = dice(p / "device/power/runtime_status") == "suspended" ? Dormida : 0; std::error_code e;
        for (const auto &x : std::filesystem::directory_iterator(p, e)) if (dice(x.path() / "status") == "connected") return o + 1;
        return o;
    }
    // Las que se pueden usar, de la mejor a la peor.
    std::vector<EGLDisplay> candidatas(int cual, bool programa) const {
        PFNEGLQUERYDEVICESEXTPROC placas = nullptr; PFNEGLGETPLATFORMDISPLAYEXTPROC pantalla = nullptr; PFNEGLQUERYDEVICESTRINGEXTPROC dato = nullptr;
        if (!pedir(placas, "eglQueryDevicesEXT") || !pedir(pantalla, "eglGetPlatformDisplayEXT")) return {GetDisplay(EGL_DEFAULT_DISPLAY)};
        constexpr size_t MaxPlacas = 16; std::array<EGLDeviceEXT, MaxPlacas> p{}; EGLint n = 0;
        placas(EGLint(p.size()), p.data(), &n); pedir(dato, "eglQueryDeviceStringEXT");
        std::vector<std::pair<int, EGLDeviceEXT>> v;
        for (int i = 0; i < n; ++i) { const int o = orden(dato ? dato(p[size_t(i)], EGL_DRM_DEVICE_FILE_EXT) : nullptr); if (cual < 0 ? programa == (o == SinPlacaDeVideo) : cual == i) v.emplace_back(o, p[size_t(i)]); }
        std::ranges::stable_sort(v, {}, &std::pair<int, EGLDeviceEXT>::first);
        std::vector<EGLDisplay> d; for (const auto &x : v) d.push_back(pantalla(EGL_PLATFORM_DEVICE_EXT, x.second, nullptr));
        return d;
    }
    bool abrir(EGLDisplay x) const {
        if (x == EGL_NO_DISPLAY || !Initialize(x, nullptr, nullptr)) return false;
        BindAPI(EGL_OPENGL_ES_API);
        const std::array<EGLint, 3> pido{EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_NONE};
        EGLConfig c = nullptr; EGLint n = 0;
        ChooseConfig(x, pido.data(), &c, 1, &n);
        // Prioridad baja: primero el escritorio.
        for (const bool baja : {true, false}) {
            const std::array<EGLint, 5> como{EGL_CONTEXT_CLIENT_VERSION, 3, baja ? EGL_CONTEXT_PRIORITY_LEVEL_IMG : EGL_NONE, EGL_CONTEXT_PRIORITY_LOW_IMG, EGL_NONE};
            const EGLContext k = CreateContext(x, n ? c : nullptr, EGL_NO_CONTEXT, como.data());
            if (k != EGL_NO_CONTEXT && MakeCurrent(x, EGL_NO_SURFACE, EGL_NO_SURFACE, k)) return true;
        }
        Terminate(x); return false;
    }
    void cargar() const {
#define CARGAR(n) if (!pedir(gl.n, "gl" #n)) mal("falta gl" #n);
        FUNCIONES(CARGAR)
    }

  public:
    Placa(int cual, bool programa) : lib(dlopen("libEGL.so.1", RTLD_NOW | RTLD_LOCAL)) {
        if (!lib) throw SinPlaca("no hay EGL");
#define CARGAR_EGL(n) n = reinterpret_cast<decltype(n)>(dlsym(lib, "egl" #n));
        DE_EGL(CARGAR_EGL)
        for (EGLDisplay x : candidatas(cual, programa)) if (abrir(x)) { cargar(); return; }
        throw SinPlaca("ninguna placa sirve");
    }
};

struct Tela { GLuint t = 0, f = 0; int w = 0, h = 0; };
inline Tela tela(int w, int h, GLenum como, GLint filtro = GL_LINEAR, GLint borde = GL_CLAMP_TO_EDGE) {
    Tela x{0, 0, w, h};
    gl.GenTextures(1, &x.t); gl.BindTexture(GL_TEXTURE_2D, x.t); gl.TexStorage2D(GL_TEXTURE_2D, 1, como, w, h);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filtro); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filtro);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, borde); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    gl.GenFramebuffers(1, &x.f); gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, x.t, 0);
    if (gl.CheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) mal("la placa no dibuja con decimales");
    gl.ClearColor(0, 0, 0, 0); gl.Clear(GL_COLOR_BUFFER_BIT);
    return x;
}

inline void soltar(const Tela &x) { gl.BindFramebuffer(GL_FRAMEBUFFER, 0); gl.DeleteFramebuffers(1, &x.f); gl.DeleteTextures(1, &x.t); }

class Pasada {
    GLuint p_;
    int unidad_ = 0;
    static std::string leer(const std::string &r) { std::ifstream f(r); if (!f) mal("falta " + r); std::stringstream s; s << f.rdbuf(); return s.str(); }
    // «//+ nombre» trae otro archivo de dibujo a ese lugar.
    static std::string armar(const std::string &dir, const std::string &n) { std::istringstream f(leer(dir + "/" + n + ".glsl")); std::string r; for (std::string l; std::getline(f, l);) r += (l.starts_with("//+ ") ? armar(dir, l.substr(4)) : l) + "\n"; return r; }
    [[noreturn]] static void queja(auto leerla, GLuint x, const std::string &n) { GLsizei l = 0; std::string e(4000, '\0'); leerla(x, GLsizei(e.size()), &l, e.data()); mal(n + ": " + e.substr(0, size_t(l))); }
    static GLuint parte(GLenum tipo, const std::string &s, const std::string &n) {
        const GLuint x = gl.CreateShader(tipo); const char *c = s.c_str(); GLint bien = 0;
        gl.ShaderSource(x, 1, &c, nullptr); gl.CompileShader(x); gl.GetShaderiv(x, GL_COMPILE_STATUS, &bien);
        if (!bien) queja(gl.GetShaderInfoLog, x, n);
        return x;
    }
    GLint donde(const char *n) const { return gl.GetUniformLocation(p_, n); }
  public:
    Pasada(const std::string &dir, const std::string &n, const std::string &vert = "", const std::string &con = "") : p_(gl.CreateProgram()) {
        const std::string v = "#version 300 es\n", c = v + con + leer(dir + "/comun.glsl"); // con: lo que solo lleva a veces
        const std::array<GLuint, 2> partes{parte(GL_VERTEX_SHADER, vert.empty() ? v + "out vec2 uv; void main() { uv = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.; gl_Position = vec4(uv * 2. - 1., 0, 1); }" : v + "precision highp float;\n" + armar(dir, vert), n + " (puntas)"), parte(GL_FRAGMENT_SHADER, c + armar(dir, n), n)};
        for (const GLuint x : partes) gl.AttachShader(p_, x);
        gl.LinkProgram(p_); GLint bien = 0; gl.GetProgramiv(p_, GL_LINK_STATUS, &bien);
        if (!bien) queja(gl.GetProgramInfoLog, p_, n);
        for (const GLuint x : partes) gl.DeleteShader(x);
        gl.UseProgram(p_);
    }
    void soltar() const { gl.DeleteProgram(p_); }
    Pasada &usar() { gl.UseProgram(p_); unidad_ = 0; return *this; }
    Pasada &con(const char *n, double a) { gl.Uniform1f(donde(n), float(a)); return *this; }
    Pasada &entero(const char *n, int a) { gl.Uniform1i(donde(n), a); return *this; }
    Pasada &con(const char *n, double a, double b) { gl.Uniform2f(donde(n), float(a), float(b)); return *this; }
    Pasada &con(const char *n, const V &a) { gl.Uniform3f(donde(n), float(a.x), float(a.y), float(a.z)); return *this; }
    Pasada &con(const char *n, const Mirada &m) { const std::array<float, 9> a{float(m.x.x), float(m.y.x), float(m.z.x), float(m.x.y), float(m.y.y), float(m.z.y), float(m.x.z), float(m.y.z), float(m.z.z)}; gl.UniformMatrix3fv(donde(n), 1, GL_FALSE, a.data()); return *this; }
    Pasada &tex(const char *n, GLuint t, GLenum tipo = GL_TEXTURE_2D) { gl.ActiveTexture(GLenum(GL_TEXTURE0 + unidad_)); gl.BindTexture(tipo, t); gl.Uniform1i(donde(n), unidad_++); return *this; }
    void en(const Tela &x) const { gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.Viewport(0, 0, x.w, x.h); gl.DrawArrays(GL_TRIANGLES, 0, 3); }
};

constexpr double Largo = .006, Corto = .002; // segundos por pedazo: con más de 6 ms, el escritorio pierde un cuadro
// Dibuja de a franjas que tardan unos milisegundos, y entre una y otra deja pasar al escritorio.
inline void deAPoco(const Pasada &p, const Tela &x, double descanso) {
    constexpr int Empieza = 8, Menos = 2, Mas = 256, AnchoMin = 64; // renglones
    static int alto = Empieza;
    gl.Enable(GL_SCISSOR_TEST);
    const int ancho = std::max(AnchoMin, x.w / 4);
    for (int y = 0; y < x.h;) {
        const int h = std::min(alto, x.h - y); double peor = 0;
        for (int i = 0; i < x.w; i += ancho) {
            const auto t = Reloj::now(); gl.Scissor(i, y, ancho, h); p.en(x); gl.Finish();
            const std::chrono::duration<double> d = Reloj::now() - t; peor = std::max(peor, d.count());
            if (descanso > 0) std::this_thread::sleep_for(d * descanso);
        }
        y += h; alto = std::clamp(peor > Largo ? alto / 2 : peor < Corto ? alto * 2 : alto, Menos, Mas);
    }
    gl.Disable(GL_SCISSOR_TEST);
}

// Lo mismo, solo en algunos pedazos de la tela: manda juntos los que entran en unos milisegundos.
struct Zona { int x, y, w, h; };
inline void deAPoco(const Pasada &p, const Tela &x, double descanso, const std::vector<Zona> &zonas) {
    static size_t juntas = 1;
    gl.Enable(GL_SCISSOR_TEST);
    for (size_t i = 0; i < zonas.size();) {
        const auto t = Reloj::now(); const size_t hasta = std::min(zonas.size(), i + juntas);
        for (; i < hasta; ++i) { const Zona &z = zonas[i]; gl.Scissor(z.x, z.y, z.w, z.h); p.en(x); }
        gl.Finish(); const std::chrono::duration<double> d = Reloj::now() - t;
        if (descanso > 0) std::this_thread::sleep_for(d * descanso);
        juntas = d.count() > Largo ? std::max<size_t>(1, juntas / 2) : d.count() < Corto ? juntas * 2 : juntas;
    }
    gl.Disable(GL_SCISSOR_TEST);
}

using Puntos = std::vector<std::array<float, 8>>;
inline void dibujarPuntos(const Puntos &p, const Tela &x, bool sumar) {
    if (p.empty()) return;
    GLuint b = 0, a = 0; gl.GenVertexArrays(1, &a); gl.BindVertexArray(a); gl.GenBuffers(1, &b); gl.BindBuffer(GL_ARRAY_BUFFER, b);
    gl.BufferData(GL_ARRAY_BUFFER, GLsizeiptr(p.size() * sizeof p[0]), p.data(), GL_STATIC_DRAW);
    for (GLuint i = 0; i < 2; ++i) { gl.EnableVertexAttribArray(i); gl.VertexAttribPointer(i, 4, GL_FLOAT, GL_FALSE, sizeof p[0], reinterpret_cast<const void *>(uintptr_t(i * 16))); gl.VertexAttribDivisor(i, 1); }
    gl.BindFramebuffer(GL_FRAMEBUFFER, x.f); gl.Viewport(0, 0, x.w, x.h); gl.Enable(GL_BLEND); gl.BlendFunc(GL_ONE, sumar ? GL_ONE : GL_ONE_MINUS_SRC_ALPHA);
    gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, GLsizei(p.size())); gl.Disable(GL_BLEND); gl.BindVertexArray(0);
}
}
