// SPDX-License-Identifier: GPL-3.0-only
// Lo que crece: los árboles, armados hoja por hoja una sola vez y guardados en una imagen, y el pasto, que se dibuja de nuevo en cada vuelta.
// Los carteles de árbol son los «impostors» de los juegos; el pasto, el de Ghost of Tsushima (GDC 2021). Las fórmulas son propias.
#pragma once
#include "climas.hpp"
#include "placa.hpp"

namespace placa {
class Plantas {
    static constexpr int Variantes = 4, Filas = 4; // de cada especie, y desde cuántas alturas se la mira
    static constexpr std::array<double, Filas> eleva{0, .38, .87, 1.5}; // las mismas que FILAS en arboles.glsl
    struct Detalle { int alto, hojas; }; // puntos de alto de cada árbol en la imagen, y de cuántas hojas se lo arma
    static constexpr Detalle Mucho{512, 24000}, Medio{256, 5000}, Poco{64, 600};
    static constexpr int AltoMucho = 720, AltoMedio = 200, Niveles = 6; // desde qué alto de foto; y copias cada vez más chicas, para los de lejos
    static constexpr int Maderas = 10 + 3 * 24;                         // los pedazos del tronco, y tres por rama (TRAMOS y POR_RAMA, en planta.vert.glsl)
    static constexpr int PuntosPorHoja = 11, Pedazo = 32768;            // una hoja de pasto cada tantos puntos de la foto; y cuántas se dibujan juntas
    static constexpr double Corte = .03, Lejos = 2.2;                   // km: hasta dónde son hojas con curva, y hasta dónde hay matas
    int W_, H_;
    static GLuint imagen(int w, int h, GLenum como, int niveles) {
        GLuint t = 0; gl.GenTextures(1, &t); gl.BindTexture(GL_TEXTURE_2D, t); gl.TexStorage2D(GL_TEXTURE_2D, niveles, como, w, h);
        for (const GLenum q : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T}) gl.TexParameteri(GL_TEXTURE_2D, q, GL_CLAMP_TO_EDGE);
        return t;
    }
    static void limpiar() { gl.ClearColor(0, 0, 0, 0); gl.Clear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT); }
    void armar(const std::string &dir, lugar::Especie a, lugar::Especie b) {
        const auto [alto, hojas] = H_ > AltoMucho ? Mucho : H_ > AltoMedio ? Medio : Poco; const int ancho = alto / 2, anchoTodo = ancho * 2 * Variantes, altoTodo = alto * Filas;
        copa = {imagen(anchoTodo, altoTodo, GL_RGBA8, Niveles), 0, anchoTodo, altoTodo}; hoja = imagen(copa.w, copa.h, GL_RGBA8, Niveles); const GLuint hondo = imagen(copa.w, copa.h, GL_DEPTH_COMPONENT24, 1);
        gl.GenFramebuffers(1, &copa.f); gl.BindFramebuffer(GL_FRAMEBUFFER, copa.f); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, copa.t, 0);
        gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT1, GL_TEXTURE_2D, hoja, 0); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, hondo, 0);
        const std::array<GLenum, 2> van{GL_COLOR_ATTACHMENT0, GL_COLOR_ATTACHMENT1}; gl.DrawBuffers(2, van.data()); limpiar();
        Pasada p(dir, "planta", "planta.vert"); gl.Enable(GL_DEPTH_TEST); gl.Enable(GL_SCISSOR_TEST);
        for (int c = 0; c < 2 * Variantes; ++c) for (int i = 0; i < Filas; ++i) {
            const lugar::Especie e = c < Variantes ? a : b; gl.Viewport(c * ancho, i * alto, ancho, alto); gl.Scissor(c * ancho, i * alto, ancho, alto);
            p.entero("especie", e).entero("variante", c).entero("maderas", Maderas).con("fino", std::sqrt(double(Mucho.hojas) / hojas)).con("eleva", eleva[size_t(i)]).con("ancho", lugar::plantas[size_t(e)].ancho); gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, Maderas + hojas); gl.Finish(); // de a uno: juntos, sin placa, piden 60 MB más
        }
        gl.Disable(GL_SCISSOR_TEST); gl.Disable(GL_DEPTH_TEST);
        for (const GLuint t : {copa.t, hoja}) { gl.BindTexture(GL_TEXTURE_2D, t); gl.GenerateMipmap(GL_TEXTURE_2D); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR); }
        gl.DeleteTextures(1, &hondo);
    }
    GLuint hondo_ = 0;
  public:
    Pasada pPasto;
    Tela copa, pasto; GLuint hoja = 0;
    Plantas(const std::string &dir, int w, int h, lugar::Especie a, lugar::Especie b, bool hay) : W_(w), H_(h), pPasto(dir, "pasto", "pasto.vert") {
        if (hay) armar(dir, a, b); else { copa = tela(4, 4, GL_RGBA8); hoja = copa.t; }
        pasto = tela(hay ? w : 4, hay ? h : 4, GL_RGBA16F, GL_NEAREST); if (!hay) return; // después de los árboles: juntos se pasan del máximo
        hondo_ = imagen(w, h, GL_DEPTH_COMPONENT24, 1); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, hondo_, 0);
    }
    void soltar() const { placa::soltar(copa); placa::soltar(pasto); for (const GLuint t : {hoja, hondo_}) gl.DeleteTextures(1, &t); }
    // De a pedazos: todo junto, sin placa, pide 45 MB más, y con placa no deja pasar al escritorio.
    static void hojas(Pasada &p, int vertices, int cuantas) {
        for (int i = 0; i < cuantas; i += Pedazo) { p.entero("primera", i); gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, vertices, std::min(Pedazo, cuantas - i)); gl.Finish(); }
    }
    // empieza: a cuántos km está el suelo más cercano que entra en la foto. Cerca, hojas con curva; lejos, matas de un triángulo.
    void crecer(Pasada &p, double empieza) const {
        gl.BindFramebuffer(GL_FRAMEBUFFER, pasto.f); gl.Viewport(0, 0, W_, H_); limpiar(); gl.Enable(GL_DEPTH_TEST);
        const int cuantas = W_ * H_ / PuntosPorHoja; if (empieza < Corte) { p.entero("tramos", 3).entero("tanda", 1).con("rango", empieza, Corte).con("borde", empieza * .1); hojas(p, 7, cuantas); }
        p.entero("tramos", 1).entero("tanda", 2).con("rango", std::max(Corte * .5, empieza), Lejos).con("borde", std::max(Corte * .9, empieza * .1)); hojas(p, 3, empieza < Corte ? cuantas : cuantas * 2); gl.Disable(GL_DEPTH_TEST);
    }
};
}
