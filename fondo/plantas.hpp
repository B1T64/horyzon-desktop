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
    int W_, H_;
    static GLuint imagen(int w, int h, GLenum como, int niveles) {
        GLuint t = 0; gl.GenTextures(1, &t); gl.BindTexture(GL_TEXTURE_2D, t); gl.TexStorage2D(GL_TEXTURE_2D, niveles, como, w, h);
        for (const GLenum q : {GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T}) gl.TexParameteri(GL_TEXTURE_2D, q, GL_CLAMP_TO_EDGE);
        return t;
    }
    static void limpiar() { gl.ClearColor(0, 0, 0, 0); gl.Clear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT); }
    void armar(const std::string &dir, lugar::Especie a, lugar::Especie b) {
        const int alto = H_ > 720 ? 512 : H_ > 200 ? 256 : 64, ancho = alto / 2, hojas = alto > 256 ? 24000 : alto > 64 ? 5000 : 600, niveles = 6;
        copa = {imagen(ancho * 8, alto * Filas, GL_RGBA8, niveles), 0, ancho * 8, alto * Filas}; hoja = imagen(copa.w, copa.h, GL_RGBA8, niveles); const GLuint hondo = imagen(copa.w, copa.h, GL_DEPTH_COMPONENT24, 1);
        gl.GenFramebuffers(1, &copa.f); gl.BindFramebuffer(GL_FRAMEBUFFER, copa.f); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, copa.t, 0);
        gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT1, GL_TEXTURE_2D, hoja, 0); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, hondo, 0);
        const std::array<GLenum, 2> van{GL_COLOR_ATTACHMENT0, GL_COLOR_ATTACHMENT1}; gl.DrawBuffers(2, van.data()); limpiar();
        Pasada p(dir, "planta", "planta.vert"); gl.Enable(GL_DEPTH_TEST); gl.Enable(GL_SCISSOR_TEST); constexpr int maderas = 10 + 3 * 24;
        for (int c = 0; c < 2 * Variantes; ++c) for (int i = 0; i < Filas; ++i) {
            const lugar::Especie e = c < Variantes ? a : b; gl.Viewport(c * ancho, i * alto, ancho, alto); gl.Scissor(c * ancho, i * alto, ancho, alto);
            p.entero("especie", e).entero("variante", c).entero("maderas", maderas).con("fino", std::sqrt(24000. / hojas)).con("eleva", eleva[size_t(i)]).con("ancho", lugar::plantas[size_t(e)].ancho); gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, maderas + hojas); gl.Finish(); // de a uno: juntos, sin placa, piden 60 MB más
        }
        gl.Disable(GL_SCISSOR_TEST); gl.Disable(GL_DEPTH_TEST);
        for (const GLuint t : {copa.t, hoja}) { gl.BindTexture(GL_TEXTURE_2D, t); gl.GenerateMipmap(GL_TEXTURE_2D); gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR); }
        gl.DeleteTextures(1, &hondo);
    }
  public:
    Pasada pPasto;
    Tela copa, pasto; GLuint hoja = 0;
    Plantas(const std::string &dir, int w, int h, lugar::Especie a, lugar::Especie b, bool hay) : W_(w), H_(h), pPasto(dir, "pasto", "pasto.vert"), pasto(tela(hay ? w : 4, hay ? h : 4, GL_RGBA16F, GL_NEAREST)) {
        if (!hay) { copa = tela(4, 4, GL_RGBA8); hoja = copa.t; return; }
        armar(dir, a, b);
        gl.BindFramebuffer(GL_FRAMEBUFFER, pasto.f); const GLuint hondo = imagen(w, h, GL_DEPTH_COMPONENT24, 1); gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, hondo, 0);
    }
    // De a pedazos: todo junto, sin placa, pide 45 MB más, y con placa no deja pasar al escritorio.
    static void hojas(Pasada &p, int vertices, int cuantas) {
        constexpr int pedazo = 32768;
        for (int i = 0; i < cuantas; i += pedazo) { p.entero("primera", i); gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, vertices, std::min(pedazo, cuantas - i)); gl.Finish(); }
    }
    // empieza: a cuántos km está el suelo más cercano que entra en la foto. Cerca, hojas con curva; lejos, matas de un triángulo.
    void crecer(Pasada &p, double empieza) const {
        constexpr double corte = .03, lejos = 2.2; gl.BindFramebuffer(GL_FRAMEBUFFER, pasto.f); gl.Viewport(0, 0, W_, H_); limpiar(); gl.Enable(GL_DEPTH_TEST);
        const int cuantas = W_ * H_ / 11; if (empieza < corte) { p.entero("tramos", 3).entero("tanda", 1).con("rango", empieza, corte).con("borde", empieza * .1); hojas(p, 7, cuantas); }
        p.entero("tramos", 1).entero("tanda", 2).con("rango", std::max(corte * .5, empieza), lejos).con("borde", std::max(corte * .9, empieza * .1)); hojas(p, 3, empieza < corte ? cuantas : cuantas * 2); gl.Disable(GL_DEPTH_TEST);
    }
};
}
