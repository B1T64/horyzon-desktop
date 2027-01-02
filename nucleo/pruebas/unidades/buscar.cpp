// SPDX-License-Identifier: GPL-3.0-only
#include "comun.hpp"
#include "buscar/aplicaciones.hpp"
#include "buscar/archivos.hpp"
#include "buscar/calculo.hpp"
#include "base/texto.hpp"
#include <clocale>
#include <libintl.h>
#include <thread>
using namespace horyzon;

static Ficha ficha(std::string n, std::string g = "", std::string k = "", double uso = 0) { return {Texto(n), Texto(g), Texto(k), Texto(""), uso}; }
static double p(const char *q, const Ficha &f) { return Consulta(q).puntaje(f); }

// Distancia de referencia (lenta y obvia) entre el patrón y el mejor pedazo del texto.
static int referencia(const std::string &t, const std::string &q) {
    std::vector<std::vector<int>> d(q.size() + 1, std::vector<int>(t.size() + 1, 0));
    for (size_t i = 1; i <= q.size(); ++i) {
        d[i][0] = i;
        for (size_t j = 1; j <= t.size(); ++j) {
            d[i][j] = std::min({d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (q[i - 1] != t[j - 1])});
            if (i > 1 && j > 1 && q[i - 1] == t[j - 2] && q[i - 2] == t[j - 1]) d[i][j] = std::min(d[i][j], d[i - 2][j - 2] + 1);
        }
    }
    return *std::ranges::min_element(d.back());
}

TEST_CASE("buscador: orden que uno espera") {
    CHECK(p("disc", ficha("Discord")) > p("disc", ficha("Uso de discos")));
    CHECK(p("configuracion", ficha("Configuración")) > 0);
    CHECK(p("dicsord", ficha("Discord")) > 0);   // letras dadas vuelta
    CHECK(p("discrd", ficha("Discord")) > 0);    // falta una
    CHECK(p("vsc", ficha("Visual Studio Code")) > 0);
    CHECK(p("cadad", ficha("c a d a d")) > 0);   // lo encontró el azar: la prueba de abajo no contaba las iniciales
    CHECK(p("roblox stu", ficha("Roblox Studio")) > 0);
    CHECK(p("roblox xyz", ficha("Roblox Studio")) == 0); // todas las palabras
    CHECK(p("zz", ficha("Discord")) == 0);
    CHECK(p("gato", ficha("Calculator", "Navegador web")) == 0);
    CHECK(p("navegador", ficha("Brave", "Navegador web")) > 0);
    CHECK(p("di", ficha("Discord", "", "", 1)) > p("di", ficha("Discos", "", "", 0)));
    CHECK(p("steam", ficha("Steam")) > p("steam", ficha("Steam Link", "", "", 1))); // el nombre exacto gana al uso
    // Principio del nombre, principio de otra palabra, iniciales, en el medio y mal escrito, en ese orden; completa gana a cortada.
    const double orden[] = {p("code", ficha("code x")), p("code", ficha("codex x")), p("code", ficha("x code")), p("code", ficha("x codex")), p("xy", ficha("xa yb")), p("xy", ficha("ax xa yb")), p("code", ficha("xcode")), p("codigo", ficha("codgo"))};
    CHECK(std::ranges::is_sorted(orden, std::greater{})); CHECK(orden[7] > 0);
}

TEST_CASE("buscador: el comparador rápido da lo mismo que el lento") {
    CHECK(rc::check("una edición como máximo", [] {
        const auto letra = rc::gen::elementOf(std::string("abcd "));
        const auto t = *rc::gen::container<std::string>(letra);
        const auto q = *rc::gen::suchThat(rc::gen::container<std::string>(rc::gen::elementOf(std::string("abcd"))), [](const std::string &s) { return s.size() >= 5 && s.size() < 40; });
        std::string iniciales; for (size_t i = 0; i < t.size(); ++i) if (t[i] != ' ' && (!i || t[i - 1] == ' ')) iniciales += t[i]; // también valen: "vsc"
        RC_ASSERT((Consulta(q).puntaje(ficha(t)) > 0) == (iniciales.contains(q) || (referencia(t, q) <= 1 && !t.empty())));
    }));
    CHECK(rc::check("no se rompe con cualquier texto", [](const std::string &a, const std::string &b) { RC_ASSERT(Consulta(a).puntaje(ficha(b, a, b)) >= 0); }));
}

TEST_CASE("cuentas") {
    const auto c = [](const char *t) { const auto r = calcular(t); return r ? r->resultado : "-"; };
    CHECK(c("2+2") == "4"); CHECK(c("2+3*4") == "14"); CHECK(c("-2^2") == "-4"); CHECK(c("2^3^2") == "512");
    CHECK(c("0,1+0,2") == "0,3"); CHECK(c("3x4") == "12"); CHECK(c("3 x (2+1)") == "9"); CHECK(c("0xff") == "255"); CHECK(c("0xff+1") == "256");
    CHECK(c("15% de 200") == "30"); CHECK(c("200+10%") == "220"); CHECK(c("200-10%") == "180"); CHECK(c("2(3+4)") == "14");
    CHECK(c("raiz(16)") == "4"); CHECK(c("sen(30)") == "0,5"); CHECK(c("5!") == "120"); CHECK(c("=7*6=") == "42"); CHECK(c("1.234,5+1") == "1235,5");
    CHECK(c("10 km a millas") == "6,21371192237 millas"); CHECK(c("100 f a c") == "37,7777777778 °C"); CHECK(c("1 gib en mib") == "1024 MiB");
    CHECK(c("90 min en horas") == "1,5 h"); CHECK(c("100 studs a metros") == "28 m"); CHECK(c("10000*10") == "100\u202F000");
    for (const char *n : {"2048", "7zip", "discord", "1/0", "3d", "", "-", "((", "10 km a kg", "raiz", "2+", "abs"}) CHECK(c(n) == "-");
    CHECK(rc::check("nunca se cae", [] { calcular(*rc::gen::container<std::string>(rc::gen::elementOf(std::string("0123456789+-*/()%!^., xeabdkmsqrtpi")))); }));
    CHECK(rc::check("suma y resta", [](int a, int b) { const auto r = calcular(std::to_string(a) + "+(" + std::to_string(b) + ")"); RC_ASSERT(r.has_value()); }));
    calcular(std::string(299, '('));
    calcular(std::string(299, '-'));
}

TEST_CASE("Exec de los .desktop") {
    CHECK(separarExec("/usr/bin/flatpak run --file-forwarding org.x -- @@u %u @@", "X", "") == std::vector<std::string>{"/usr/bin/flatpak", "run", "--file-forwarding", "org.x", "--"});
    CHECK(separarExec("\"/a b/c\" --n %c 100%%", "Mi App", "") == std::vector<std::string>{"/a b/c", "--n", "Mi App", "100%"});
    CHECK(separarExec("x %i %c", "", "logo") == std::vector<std::string>{"x", "--icon", "logo", ""});
    CHECK(separarExec("x %i %f %U", "", "") == std::vector<std::string>{"x"}); // sin ícono ni archivos no quedan huecos
    CHECK(separarExec(R"(  "a \"b\" \\" ""  c%)", "", "") == std::vector<std::string>{R"(a "b" \)", "", "c%"});
}

TEST_CASE("aplicaciones: lee, tapa, esconde y recuerda el uso") {
    namespace fs = std::filesystem;
    const fs::path d = fs::current_path() / ("prueba-" + std::to_string(getpid()));
    fs::create_directories(d / "a"); fs::create_directories(d / "b");
    const auto crear = [&](const char *r, const char *t) { std::ofstream(d / r) << "[Desktop Entry]\nType=Application\n" << t; };
    crear("a/uno.desktop", "Name=Uno mio\nExec=uno\n");
    crear("b/uno.desktop", "Name=Uno viejo\nExec=uno\n");
    crear("b/dos.desktop", "Name=Two\nName[es]=Dos\nExec=dos %U\nStartupWMClass=DosVentana\nCategories=Game;\n[Desktop Action x]\nName=Otra\nExec=no\n");
    crear("b/tres.desktop", "Name=Tres\nExec=tres\nNoDisplay=true\n");
    {
        Aplicaciones a({d / "a", d / "b"}, d / "uso", "es");
        REQUIRE(a.todas().size() == 2);
        CHECK(a.porId("uno")->nombre == "Uno mio");
        CHECK(a.porId("dos")->nombre == "Dos"); CHECK(a.porId("dos")->juego);
        CHECK(a.porId("dos")->comando == std::vector<std::string>{"dos"});
        CHECK(a.porVentana("dosventana")->id == "dos");
        CHECK(a.buscar("two", 5).size() == 1); // también por el nombre en inglés
        a.usar("dos"); a.usar("dos");
        CHECK(a.buscar("", 5)[0]->id == "dos");
        CHECK_FALSE(a.actualizar());
    }
    crear("a/arbol.desktop", "Name=Árbol\nExec=arbol\n"); crear("a/zeta.desktop", "Name=abeja\nExec=zeta\n");
    {
        std::vector<std::string> orden;
        for (const Aplicaciones a({d / "a", d / "b"}, d / "uso", "es"); const auto *x : a.porNombre()) orden.push_back(x->id);
        CHECK(orden == std::vector<std::string>{"zeta", "arbol", "dos", "uno"}); // ni el uso, ni las mayúsculas, ni los acentos cambian el orden
    }
    CHECK(Aplicaciones({d / "a", d / "b"}, d / "uso", "es").buscar("", 5)[0]->id == "dos");
    fs::remove_all(d);
}

TEST_CASE("aplicaciones: cada dato de un .desktop, también los repetidos y los mal escritos") {
    Carpeta c;
    const auto leida = [&](const std::string &t) { c.escribir("a/x.desktop", t); const Aplicaciones a({c.r / "a"}, c.r / "uso", "es"); return a.todas().empty() ? Aplicacion{} : a.todas()[0]; };
    const std::string base = "[Desktop Entry]\nType=Application\nName=Uno\nExec=uno\n";
    auto a = leida("# nota\nName=Afuera\n[Desktop Entry]\r\nType = Application\r\nName =  Uno\r\nName[es]=Una\nName[pt]=Um\nGenericName=Gen\nGenericName[es]=Cosa\nComment=C\nExec=uno\nExec=dos\nIcon=i\nTerminal=1\nStartupWMClass=K\nKeywords=k;\nKeywords[es]=clave;\nsin igual\n#Exec=tres\nCategories=Network;\n");
    CHECK(a.nombre == "Una"); CHECK(a.detalle == "Cosa"); CHECK(a.icono == "i"); CHECK(a.clase == "K"); CHECK(a.terminal); CHECK(a.tipo == "Internet"); CHECK_FALSE(a.juego);
    CHECK(a.comando == std::vector<std::string>{"dos"}); // de lo repetido vale lo último
    for (const char *q : {"clave", "uno", "cosa"}) { CAPTURE(q); CHECK(Consulta(q).puntaje(a.ficha) > 0); }
    a = leida(base + "GenericName=Uno\nComment=Igual que el nombre\nComment[es]=\n");
    CHECK(a.detalle == "Igual que el nombre"); CHECK(a.tipo == "Varios"); CHECK_FALSE(a.terminal);
    CHECK(leida(base + "NoDisplay=false\nOnlyShowIn=KDE;GNOME;\n").nombre == "Uno");
    for (const char *t : {"NoDisplay=true\n", "Hidden=1\n", "NoDisplay=true\nNoDisplay=false\n", "OnlyShowIn=KDE;\n", "Type=Link\n", "Exec=\n", "Exec=@@ @@\n", "Name=\n"}) { CAPTURE(t); CHECK(leida(base + t).id.empty()); }
}

// Un catálogo de gettext (.mo): cabecera, dónde está cada texto, y los textos. Ordenados por el original.
static std::string catalogo(const std::map<std::string, std::string> &textos) {
    std::string tabla[2], cuerpo;
    const auto n = std::uint32_t(textos.size()), empieza = 28 + 16 * n;
    const auto numero = [](std::uint32_t x) { return std::string(reinterpret_cast<const char *>(&x), sizeof x); };
    for (int cual : {0, 1}) for (const auto &[de, a] : textos) {
        const std::string &t = cual ? a : de;
        tabla[cual] += numero(t.size()) + numero(empieza + cuerpo.size());
        cuerpo += t + '\0';
    }
    return numero(0x950412de) + numero(0) + numero(n) + numero(28) + numero(28 + 8 * n) + numero(0) + numero(empieza) + tabla[0] + tabla[1] + cuerpo;
}

TEST_CASE("aplicaciones: las de Ubuntu, con la traducción en un catálogo aparte") {
    setenv("LANGUAGE", "es", 1); // manda sobre el idioma puesto: con el de la PC en otro, no traducía
    const char *puesto = nullptr;
    for (const char *l : {"es_ES.UTF-8", "es_AR.UTF-8", "es_US.UTF-8", "es_MX.UTF-8"}) if (!puesto) puesto = std::setlocale(LC_MESSAGES, l);
    if (!puesto) SKIP("este sistema no tiene el español instalado: gettext no traduce");
    Carpeta c;
    c.escribir("l/es/LC_MESSAGES/horyzon-prueba.mo", catalogo({{"", "Content-Type: text/plain; charset=UTF-8\n"}, {"Clocks", "Relojes"}, {"time;alarm;", "hora;despertador;"}, {"Tell the time", "Qué hora es acá"}}));
    bindtextdomain("horyzon-prueba", (c.r / "l").c_str());
    const auto leida = [&](const std::string &t) { c.escribir("a/x.desktop", "[Desktop Entry]\nType=Application\nExec=x\n" + t); const Aplicaciones a({c.r / "a"}, c.r / "uso", "es"); return a.todas().empty() ? Aplicacion{} : a.todas()[0]; };
    const std::string ingles = "Name=Clocks\nComment=Tell the time\nKeywords=time;alarm;\n";
    for (const char *clave : {"X-Ubuntu", "X-GNOME", "X-Debian"}) {
        CAPTURE(clave);
        const auto a = leida(ingles + clave + "-Gettext-Domain=horyzon-prueba\n");
        CHECK(a.nombre == "Relojes"); CHECK(a.detalle == "Qué hora es acá"); // la tilde llega entera
        for (const char *q : {"relojes", "clocks", "despertador", "alarm"}) { CAPTURE(q); CHECK(Consulta(q).puntaje(a.ficha) > 0); }
    }
    CHECK(leida(ingles + "Name[es]=Horas\nX-Ubuntu-Gettext-Domain=horyzon-prueba\n").nombre == "Horas"); // manda el archivo
    for (const char *t : {"", "X-Ubuntu-Gettext-Domain=\n", "X-Ubuntu-Gettext-Domain=no-existe\n"}) { CAPTURE(t); CHECK(leida(ingles + t).nombre == "Clocks"); }
    CHECK(leida("Name=\nX-Ubuntu-Gettext-Domain=horyzon-prueba\n").id.empty()); // el vacío no trae la cabecera del catálogo
    std::setlocale(LC_MESSAGES, "C");
}

TEST_CASE("archivos: encuentra lo propio y saltea lo generado y lo oculto") {
    Carpeta c;
    for (const char *n : {"Documentos/Apunte de Física.pdf", "proy/src/main.cpp", "proy/node_modules/x/main.js", "proy/build/main.o", ".oculto/main.txt"}) c.escribir(n, "x");
    auto l = recorrer(c.r, 1000, 7);
    std::vector<std::string> n; for (auto &a : l) if (!a.esCarpeta) n.push_back(a.nombre);
    std::ranges::sort(n);
    CHECK(n == std::vector<std::string>{"Apunte de Física.pdf", "main.cpp"});
    CHECK(recorrer(c.r, 2, 7).size() == 2);
    c.escribir("vs/1/workspace.json", "{\"folder\":\"file://" + (c.r / "proy").string() + "\"}");
    c.escribir("vs/2/workspace.json", "{\"folder\":\"vscode-remote://x/y\"}");
    auto p = proyectosDeCode(c.r / "vs");
    REQUIRE(p.size() == 1); CHECK(p[0].nombre == "proy");
    Archivos a(c.r); a.refrescar();
    for (int i = 0; i < 100 && !a.cuantos(); ++i) std::this_thread::sleep_for(std::chrono::milliseconds(10));
    auto r = a.buscar(Consulta("fisica"), 5);
    REQUIRE(r.size() == 1); CHECK(r[0].ruta().ends_with("Documentos/Apunte de Física.pdf"));
    a.soltar(); CHECK(a.cuantos() == 0);
}
