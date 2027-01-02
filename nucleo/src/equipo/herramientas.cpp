// SPDX-License-Identifier: GPL-3.0-only
// Texto desde una captura: IDEA de Text Extractor / Frog y de end-4. La captura la hace Captura.qml.
// Tesseract se carga solo cuando se usa, así no ocupa memoria ni es obligatorio tenerlo.
#include "equipo/herramientas.hpp"
#include <climits>
#include <cstdio>
#include <dlfcn.h>
#include <memory>

namespace horyzon {
using nlohmann::json;
namespace {
bool nota(const Mandar &m, const char *titulo, const std::string &texto, const char *icono) { return m({{"hace", "nota"}, {"titulo", titulo}, {"texto", texto}, {"icono", icono}}); }

class Biblioteca { // se carga al usarla y queda cargada
public:
    bool esta() const { return l_; }
    bool sirve() const { return sirve_; } // está y trae todo lo que se le pide

protected:
    explicit Biblioteca(const char *archivo, int modo = 0) : l_(dlopen(archivo, RTLD_NOW | modo)), sirve_(l_) {}
    template <class F> void trae(F *&f, const char *nombre) { f = l_ ? reinterpret_cast<F *>(dlsym(l_, nombre)) : nullptr; sirve_ = sirve_ && f; }

private:
    void *l_;
    bool sirve_;
};
struct Leptonica : Biblioteca { // las imágenes
    void *(*leer)(const char *), *(*gris)(void *, int), *(*agrandar)(void *, float, float), (*tirar)(void **);
    int (*ancho)(void *), (*alto)(void *), (*punto)(void *, int, int, unsigned *);
    Leptonica() : Biblioteca("libleptonica.so.6", RTLD_GLOBAL) {
        trae(leer, "pixRead"); trae(gris, "pixConvertTo8"); trae(agrandar, "pixScale"); trae(tirar, "pixDestroy");
        trae(ancho, "pixGetWidth"); trae(alto, "pixGetHeight"); trae(punto, "pixGetPixel");
    }
};
// IDEA de "screen-toolkit" (Noctalia): el mismo recorte sirve para un código QR.
struct Zbar : Biblioteca {
    static constexpr int todos = 0, qr = 64;             // zbar_symbol_type_t, de zbar.h
    static constexpr int leerlo = 0, bytesTalCual = 4;   // zbar_config_t
    void *(*lector)(), (*sinLector)(void *), *(*crear)(), (*borrar)(void *);
    int (*ajuste)(void *, int, int, int), (*mirar)(void *, void *);
    void (*formato)(void *, unsigned long), (*medida)(void *, unsigned, unsigned), (*datos)(void *, const void *, unsigned long, void (*)(void *));
    const void *(*primero)(const void *);
    const char *(*texto)(const void *);
    Zbar() : Biblioteca("libzbar.so.0") {
        trae(lector, "zbar_image_scanner_create"); trae(sinLector, "zbar_image_scanner_destroy"); trae(ajuste, "zbar_image_scanner_set_config"); trae(mirar, "zbar_scan_image");
        trae(crear, "zbar_image_create"); trae(borrar, "zbar_image_destroy"); trae(formato, "zbar_image_set_format"); trae(medida, "zbar_image_set_size");
        trae(datos, "zbar_image_set_data"); trae(primero, "zbar_image_first_symbol"); trae(texto, "zbar_symbol_get_data");
    }
};
struct Tesseract : Biblioteca {
    void *(*crear)(), (*borrar)(void *), (*imagen)(void *, void *), (*soltar)(const char *);
    int (*empezar)(void *, const char *, const char *);
    char *(*texto)(void *);
    Tesseract() : Biblioteca("libtesseract.so.5") {
        trae(crear, "TessBaseAPICreate"); trae(borrar, "TessBaseAPIDelete"); trae(imagen, "TessBaseAPISetImage2");
        trae(empezar, "TessBaseAPIInit3"); trae(texto, "TessBaseAPIGetUTF8Text"); trae(soltar, "TessDeleteText");
    }
};

// Algo que dio una biblioteca y que se devuelve solo con su propia función; Leptonica la quiere con la dirección del puntero.
struct Soltar {
    void (*una)(void *) = nullptr;
    void (*porDireccion)(void **) = nullptr;
    void operator()(void *p) const { if (una) una(p); else porDireccion(&p); }
};
using Propio = std::unique_ptr<void, Soltar>;
Propio propio(void *p, void (*soltar)(void *)) { return {p, {.una = soltar}}; }
Propio propio(void *p, void (*soltar)(void **)) { return {p, {.porDireccion = soltar}}; }

// El código de un formato de imagen (fourcc): sus cuatro letras, la primera en el byte de abajo.
constexpr unsigned long cuatroLetras(std::string_view letras) {
    unsigned long r = 0;
    for (size_t i = 0; i < letras.size(); ++i) r |= static_cast<unsigned long>(letras[i]) << (CHAR_BIT * i);
    return r;
}
constexpr float agrandado = 3;         // la letra de pantalla es chica para Tesseract
constexpr size_t largoDelAviso = 200;  // bytes: el aviso muestra el comienzo

std::string puntos(const Leptonica &lep, void *g) { // la imagen en gris, un byte por punto
    const int w = lep.ancho(g), h = lep.alto(g);
    std::string b(size_t(w) * h, '\0');
    for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) { unsigned v = 0; lep.punto(g, x, y, &v); b[size_t(y) * w + x] = char(v); }
    return b;
}
}

std::string leerQr(const std::string &imagen) {
    const Leptonica lep;
    const Zbar z;
    if (!lep.sirve() || !z.sirve()) return "";
    const auto p = propio(lep.leer(imagen.c_str()), lep.tirar), g = propio(p ? lep.gris(p.get(), 0) : nullptr, lep.tirar);
    if (!g) return "";
    std::string b = puntos(lep, g.get());
    const auto lector = propio(z.lector(), z.sinLector), i = propio(z.crear(), z.borrar);
    z.ajuste(lector.get(), Zbar::todos, Zbar::leerlo, 0);  // ninguno...
    z.ajuste(lector.get(), Zbar::qr, Zbar::leerlo, 1); // ...salvo QR: los de barras se confunden con texto
    z.ajuste(lector.get(), Zbar::qr, Zbar::bytesTalCual, 1); // los bytes tal cual: si no, adivina el idioma y rompe la ñ
    constexpr auto gris = cuatroLetras("Y800");
    z.formato(i.get(), gris); // un byte por punto
    z.medida(i.get(), lep.ancho(g.get()), lep.alto(g.get()));
    z.datos(i.get(), b.data(), b.size(), nullptr);
    const void *s = z.mirar(lector.get(), i.get()) > 0 ? z.primero(i.get()) : nullptr;
    return s ? z.texto(s) : "";
}

std::string leerTexto(const std::string &imagen, std::string &error) {
    const Leptonica lep;
    const Tesseract tes;
    if (!lep.esta() || !tes.esta()) { error = "Falta instalar tesseract-ocr"; return ""; }
    if (!lep.sirve() || !tes.sirve()) { error = "Esta versión de Tesseract no sirve"; return ""; }
    const auto pix = propio(lep.leer(imagen.c_str()), lep.tirar);
    if (!pix) { error = "No pude abrir la captura"; return ""; }
    const auto grande = propio(lep.agrandar(pix.get(), agrandado, agrandado), lep.tirar);
    const auto api = propio(tes.crear(), tes.borrar);
    if (tes.empezar(api.get(), nullptr, "spa+eng") != 0) { error = "Falta el idioma: instalá tesseract-ocr-spa y tesseract-ocr-eng"; return ""; }
    tes.imagen(api.get(), grande ? grande.get() : pix.get());
    std::string r;
    if (char *t = tes.texto(api.get())) { r = t; tes.soltar(t); }
    while (!r.empty() && std::isspace((unsigned char)r.back())) r.pop_back();
    if (r.empty()) error = "No encontré texto ahí";
    return r;
}

int copiarTexto(const Mandar &mandar, const std::string &ruta) {
    std::string error, t = leerQr(ruta);
    const bool qr = !t.empty();
    if (!qr) t = leerTexto(ruta, error);
    if (t.empty()) { nota(mandar, "Sin texto", error, "dialog-warning"); return 1; }
    mandar({{"hace", "copiar"}, {"texto", t}});
    nota(mandar, qr ? "Código QR copiado" : "Texto copiado", t.substr(0, largoDelAviso), "edit-copy");
    return 0;
}
}
