// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se puede poner en la barra o suelto en el escritorio. Las listas de abajo son datos: para sumar algo alcanza con un renglón.
// n nombre, i ícono, c categoría. Además, según qué sea:
//   barra: archivo de piezas/ para la barra. Si no está, es un botón con su ícono (y dato(), si hay).
//   tarjeta: archivo de piezas/ para el escritorio, con sus opciones en p. sinVidrio: se dibuja sin recuadro.
//   panel: el menú que abre. partes: lo que ese menú trae adentro, que se puede sacar afuera.
//   f: lo que hace al tocarlo. on: si está prendido (entonces es un interruptor). ajuste: prende y apaga ese ajuste; viene es cómo viene.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.servicios.equipo

Singleton {
    id: raiz
    readonly property var categorias: [
        { c: "sonido", n: "Sonido y música", i: "audio-speakers-symbolic" },
        { c: "hora", n: "Hora y clima", i: "clock-symbolic" },
        { c: "pc", n: "La PC", i: "computer-symbolic" },
        { c: "llaves", n: "Prender y apagar", i: "system-shutdown-symbolic" },
        { c: "herramientas", n: "Herramientas", i: "applications-utilities-symbolic" },
        { c: "anotar", n: "Anotar", i: "accessories-text-editor-symbolic" },
        { c: "ventanas", n: "Ventanas y menús", i: "view-grid-symbolic" },
        { c: "programas", n: "Programas", i: "applications-other-symbolic" },
        { c: "carpetas", n: "Carpetas", i: "folder-symbolic" },
        { c: "sesion", n: "Apagar y salir", i: "system-lock-screen-symbolic" },
        { c: "adornos", n: "Adornos", i: "applications-graphics-symbolic" },
        { c: "otros", n: "Hechos por otros", i: "application-x-addon-symbolic" }
    ]
    // Segundos como en un reloj: 4:05. Con horas, 1:02:05; sin ellas los minutos siguen de largo, 62:05.
    function reloj(s: real, conHoras: bool): string {
        const dos = n => String(n).padStart(2, "0"), m = Math.floor(s / 60), h = conHoras ? Math.floor(m / 60) : 0;
        return (h ? h + ":" + dos(m % 60) : m) + ":" + dos(Math.floor(s % 60));
    }
    function pc(x: var): string { return Math.round((x ?? 0) * 100) + "%"; }
    // Desde cuándo un número de la PC se pone en rojo.
    readonly property int caliente: 80 // °C: todavía anda, pero ya sopla fuerte
    readonly property real memoriaLlena: 0.85
    readonly property real discoLleno: 0.9
    readonly property int kb: 1024 // bytes
    readonly property int mb: 1024 * kb
    function grados(x: var): string { return x ? Math.round(x) + "°" : ""; }
    function veloz(b: real): string { return b >= mb ? (b / mb).toFixed(1).replace(".", ",") + " MB/s" : b >= kb ? Math.round(b / kb) + " KB/s" : "0"; }

    readonly property var cable: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var redWifi: wifi?.networks.values.find(r => r.connected) ?? null
    readonly property var azul: Bluetooth.defaultAdapter
    readonly property int azules: azul?.devices.values.filter(d => d.connected).length ?? 0
    readonly property int energia: PowerProfiles.profile
    readonly property bool sinInternet: Networking.connectivity === NetworkConnectivity.Limited || Networking.connectivity === NetworkConnectivity.Portal

    readonly property var cosas: ({
        // Sonido y música
        sonido: { c: "sonido", n: "Sonido", i: "audio-volume-high-symbolic", barra: "BarraSonido", panel: "sonido", partes: ["volumen", "salidas", "mezclador", "microfono"] },
        volumen: { c: "sonido", n: "Barra de volumen", i: "audio-volume-medium-symbolic", tarjeta: "Volumenes", p: { que: "parlante" } },
        salidas: { c: "sonido", n: "Dónde se escucha", i: "audio-speakers-symbolic", tarjeta: "Volumenes", p: { que: "salidas" } },
        mezclador: { c: "sonido", n: "Volumen de cada programa", i: "multimedia-volume-control-symbolic", tarjeta: "Volumenes", p: { que: "programas" } },
        microfono: { c: "sonido", n: "Micrófono", i: "audio-input-microphone-symbolic", tarjeta: "Volumenes", p: { que: "micro" } },
        musica: { c: "sonido", n: "Lo que suena", i: "audio-x-generic-symbolic", barra: "BarraMusica", panel: "musica", partes: ["reproductor", "espectro"] },
        reproductor: { c: "sonido", n: "Reproductor", i: "multimedia-player-symbolic", tarjeta: "Reproductor" },
        espectro: { c: "sonido", n: "Rayas del sonido", i: "media-eq-symbolic", tarjeta: "Espectro", sinVidrio: true, barra: "BarraRayas" },
        anterior: { c: "sonido", n: "Canción anterior", i: "media-skip-backward-symbolic", f: () => Sonido.musica?.previous() },
        pausa: { c: "sonido", n: "Pausa", i: "media-playback-pause-symbolic", icono: () => Sonido.musica?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", f: () => Sonido.musica?.togglePlaying() },
        siguiente: { c: "sonido", n: "Canción siguiente", i: "media-skip-forward-symbolic", f: () => Sonido.musica?.next() },
        callar: { c: "sonido", n: "Callar todo", i: "audio-volume-muted-symbolic", on: () => Sonido.parlante?.audio?.muted ?? false, f: () => { const a = Sonido.parlante?.audio; if (a) a.muted = !a.muted; } },
        callarMicro: { c: "sonido", n: "Callar el micrófono", i: "microphone-sensitivity-muted-symbolic", on: () => Sonido.micro?.audio?.muted ?? false, f: () => { const a = Sonido.micro?.audio; if (a) a.muted = !a.muted; } },

        // Hora y clima
        hora: { c: "hora", n: "Hora y clima", i: "clock-symbolic", barra: "BarraHora", panel: "avisos", partes: ["calendario", "clima", "cuenta", "avisos"] },
        relojgrande: { c: "hora", n: "Reloj grande", i: "clock-alt-symbolic", tarjeta: "RelojGrande", sinVidrio: true },
        relojagujas: { c: "hora", n: "Reloj de agujas", i: "clock-app-symbolic", tarjeta: "RelojAgujas", sinVidrio: true },
        calendario: { c: "hora", n: "Calendario", i: "x-office-calendar-symbolic", tarjeta: "Almanaque" },
        clima: { c: "hora", n: "Clima de la semana", i: "weather-few-clouds-symbolic", tarjeta: "Pronostico", icono: () => (Clima.ahora?.icono ?? "weather-few-clouds") + "-symbolic", dato: () => Clima.ahora ? Clima.ahora.t + "°" : "" },
        cuenta: { c: "hora", n: "Cuenta regresiva", i: "alarm-symbolic", tarjeta: "Regresiva", dato: () => Cuenta.falta > 0 ? Cuenta.texto : "" },
        cronometro: { c: "hora", n: "Cronómetro", i: "hourglass-symbolic", tarjeta: "Cronometro", dato: () => Cronos.va ? Cronos.texto : "" },
        faltan: { c: "hora", n: "Cuánto falta para…", i: "calendar-today-symbolic", tarjeta: "Faltan" },
        avance: { c: "hora", n: "Cuánto va del día y del año", i: "content-loading-symbolic", tarjeta: "Avance" },

        // La PC
        sistema: { c: "pc", n: "Cómo está la PC", i: "utilities-system-monitor-symbolic", barra: "BarraSistema", panel: "sistema", partes: ["procesador", "placa", "memoria", "internet", "gasta"] },
        procesador: { c: "pc", n: "Procesador", i: "computer-chip-symbolic", tarjeta: "Medidor", p: { que: "cpu" }, dato: () => pc(Motor.sistema.cpu) },
        placa: { c: "pc", n: "Placa de video", i: "video-display-symbolic", tarjeta: "Medidor", p: { que: "placa" }, dato: () => pc(Motor.sistema.placa) },
        memoria: { c: "pc", n: "Memoria", i: "media-flash-symbolic", tarjeta: "Medidor", p: { que: "memoria" }, dato: () => pc(Motor.sistema.memoria) },
        internet: { c: "pc", n: "Velocidad de internet", i: "network-transmit-receive-symbolic", tarjeta: "Medidor", p: { que: "red" }, mide: true, dato: () => "↓ " + veloz(Motor.detalle.baja ?? 0) },
        temperatura: { c: "pc", n: "Temperatura", i: "weather-clear-symbolic", tarjeta: "Temperaturas", dato: () => grados(Math.max(Motor.sistema.temp ?? 0, Motor.sistema.tempPlaca ?? 0)) },
        gasta: { c: "pc", n: "Lo que más gasta", i: "view-list-symbolic", tarjeta: "Gasta", mide: true },
        disco: { c: "pc", n: "Espacio en el disco", i: "drive-harddisk-symbolic", tarjeta: "Lugar", dato: () => Disco.total ? Disco.gb(Disco.libre) : "" },
        prendida: { c: "pc", n: "Hace cuánto está prendida", i: "computer-symbolic", tarjeta: "Prendida" },
        usb: { c: "pc", n: "Memorias USB", i: "drive-removable-media-symbolic", tarjeta: "Memorias" },
        bateria: { c: "pc", n: "Batería", i: "battery-good-symbolic", si: () => Bateria.hay, barra: "BarraBateria", tarjeta: "Carga" },

        // Prender y apagar
        red: { c: "llaves", n: "Red", i: "network-wired-symbolic", icono: () => cable ? "network-wired-symbolic" : redWifi ? "network-wireless-symbolic" : "network-offline-symbolic", t: () => cable ? "Cable" : redWifi?.name ?? (wifi ? "Wifi" : "Red"), d: () => cable || redWifi ? (sinInternet ? "Sin internet" : "Conectado") : "Sin conexión", on: () => cable !== null || redWifi !== null, f: () => { Motor.panel = "control"; } },
        bluetooth: { c: "llaves", n: "Bluetooth", i: "bluetooth-active-symbolic", si: () => azul !== null, icono: () => azul?.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic", d: () => !azul?.enabled ? "Apagado" : azules === 1 ? "1 conectado" : azules ? azules + " conectados" : "Prendido", on: () => azul?.enabled ?? false, f: () => { if (azul) azul.enabled = !azul.enabled; } },
        nomolestar: { c: "llaves", n: "No molestar", i: "notifications-disabled-symbolic", d: () => Motor.juego ? "Automático: estás jugando" : Avisos.noMolestar ? "Se guardan sin avisar" : "", on: () => Avisos.noMolestar || Motor.juego, f: () => { Avisos.noMolestar = !Avisos.noMolestar; } },
        luz: { c: "llaves", n: "Luz nocturna", i: "night-light-symbolic", d: () => !Noche.sirve ? "Esta pantalla no deja" : Noche.modo === "horario" ? "De " + Noche.desde + " a " + Noche.hasta + " h" : "", puede: () => Noche.sirve, on: () => Noche.activa, f: () => Noche.alternar() },
        cafe: { c: "llaves", n: "No apagar", i: "preferences-desktop-screensaver-symbolic", d: () => Motor.cafe || Motor.juego ? "La pantalla queda prendida" : "", on: () => Motor.cafe || Motor.juego, f: () => { Motor.cafe = !Motor.cafe; } },
        energia: { c: "llaves", n: "Energía", i: "power-profile-balanced-symbolic",
            icono: () => energia === PowerProfile.Performance ? "power-profile-performance-symbolic" : energia === PowerProfile.PowerSaver ? "power-profile-power-saver-symbolic" : "power-profile-balanced-symbolic",
            t: () => energia === PowerProfile.Performance ? "Rendimiento" : energia === PowerProfile.PowerSaver ? "Ahorro" : "Equilibrado", d: () => "Tocá para cambiar", on: () => energia !== PowerProfile.Balanced,
            f: () => { PowerProfiles.profile = energia === PowerProfile.PowerSaver ? PowerProfile.Balanced : energia === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver; } },
        achicar: { c: "llaves", n: "Que entren todas", i: "view-fullscreen-symbolic", d: () => "Achica las ventanas", ajuste: "achicar", viene: true },
        dockfijo: { c: "llaves", n: "Dock siempre a la vista", i: "go-bottom-symbolic", ajuste: "dockSiempre", viene: false },
        rayas: { c: "llaves", n: "Dibujar el sonido", i: "media-eq-symbolic", ajuste: "rayas", viene: true },
        reabrirsolo: { c: "llaves", n: "Reabrir todo al entrar", i: "document-open-recent-symbolic", ajuste: "reabrir", viene: false },
        colores: { c: "llaves", n: "Colores del fondo", i: "applications-graphics-symbolic", ajuste: "coloresDelFondo", viene: false },

        // Herramientas
        buscador: { c: "herramientas", n: "Buscar", i: "system-search-symbolic", panel: "buscador" },
        copiado: { c: "herramientas", n: "Portapapeles", i: "edit-paste-symbolic", panel: "copiado" },
        captura: { c: "herramientas", n: "Captura", i: "camera-photo-symbolic", f: () => capturar("foto") },
        copiartexto: { c: "herramientas", n: "Copiar texto", i: "scanner-symbolic", f: () => capturar("texto") },
        copiarcolor: { c: "herramientas", n: "Copiar color", i: "color-select-symbolic", f: () => capturar("color") },
        grabar: { c: "herramientas", n: "Grabar", i: "media-record-symbolic", t: () => Grabadora.grabando ? "Parar" : "Grabar", activa: () => Grabadora.grabando, f: () => { Motor.panel = ""; if (Grabadora.grabando) Grabadora.alternar(); else capturar("video"); } },
        atajos: { c: "herramientas", n: "Atajos", i: "input-keyboard-symbolic", panel: "atajos" },
        ajustes: { c: "herramientas", n: "Ajustes", i: "emblem-system-symbolic", panel: "ajustes" },
        editar: { c: "herramientas", n: "Editar el escritorio", i: "document-edit-symbolic", f: () => { Motor.panel = "editar"; } },
        otrofondo: { c: "herramientas", n: "Otro fondo", i: "preferences-desktop-wallpaper-symbolic", f: () => Fondos.otro() },
        procesos: { c: "herramientas", n: "Todos los procesos", i: "org.gnome.SystemMonitor-symbolic", f: () => Motor.correr(["gnome-system-monitor"]) },
        dolar: { c: "herramientas", n: "Dólar", i: "money-symbolic", tarjeta: "Dolar", dato: () => Moneda.blue ? "$" + Moneda.escribir(Moneda.blue.venta) : "" },

        // Anotar
        notas: { c: "anotar", n: "Notas", i: "accessories-text-editor-symbolic", panel: "notas", partes: ["cuaderno"] },
        cuaderno: { c: "anotar", n: "Cuaderno", i: "notes-app-symbolic", tarjeta: "Papel" },
        tareas: { c: "anotar", n: "Lista de tareas", i: "checkbox-checked-symbolic", tarjeta: "Tareas" },
        nota: { c: "anotar", n: "Papelito", i: "document-new-symbolic", tarjeta: "Papelito", sinVidrio: true, varias: true, soloSuelta: true },

        // Ventanas y menús
        vista: { c: "ventanas", n: "Ver todas las ventanas", i: "view-grid-symbolic", activa: () => Motor.vista, f: () => Motor.pedir("vista") },
        grupos: { c: "ventanas", n: "Escritorios", i: "view-paged-symbolic", barra: "BarraGrupos" },
        botones: { c: "ventanas", n: "Minimizar, agrandar y cerrar", i: "window-close-symbolic", barra: "BarraVentana" },
        titulo: { c: "ventanas", n: "Nombre de la ventana", i: "format-text-plaintext-symbolic", barra: "BarraTitulo", panel: "acomodar" },
        cajon: { c: "ventanas", n: "Programas que bajan", i: "go-down-symbolic", barra: "BarraCajon" },
        bandeja: { c: "ventanas", n: "Íconos de los programas", i: "view-more-symbolic", barra: "BarraBandeja" },
        indicadores: { c: "ventanas", n: "Avisitos: micrófono, grabando…", i: "dialog-information-symbolic", barra: "BarraIndicadores" },
        control: { c: "ventanas", n: "Panel de control", i: "preferences-system-symbolic", panel: "control", partes: ["red", "bluetooth", "nomolestar", "luz", "cafe", "energia", "volumen", "reproductor", "usb", "captura", "copiartexto", "copiarcolor", "grabar", "notas", "atajos", "ajustes", "bloquear", "prendida"] },
        avisos: { c: "ventanas", n: "Avisos", i: "mail-unread-symbolic", tarjeta: "ListaAvisos", dato: () => Avisos.lista.length || "" },
        acomodar: { c: "ventanas", n: "Acomodar", i: "view-dual-symbolic", panel: "acomodar" },
        ordenar: { c: "ventanas", n: "Ordenar todo por tipo", i: "view-list-bullet-symbolic", f: () => Motor.pedir("ordenar") },
        reabrir: { c: "ventanas", n: "Volver a abrir", i: "edit-undo-symbolic", f: () => Motor.pedir("reabrir") },

        // Carpetas
        escritorio: { c: "carpetas", n: "Escritorio", i: "user-desktop-symbolic", carpeta: "DESKTOP" },
        descargas: { c: "carpetas", n: "Descargas", i: "folder-download-symbolic", carpeta: "DOWNLOAD" },
        documentos: { c: "carpetas", n: "Documentos", i: "folder-documents-symbolic", carpeta: "DOCUMENTS" },
        imagenes: { c: "carpetas", n: "Imágenes", i: "folder-pictures-symbolic", carpeta: "PICTURES" },
        videos: { c: "carpetas", n: "Videos", i: "folder-videos-symbolic", carpeta: "VIDEOS" },
        cmusica: { c: "carpetas", n: "Música", i: "folder-music-symbolic", carpeta: "MUSIC" },
        personal: { c: "carpetas", n: "Carpeta personal", i: "go-home-symbolic", f: () => Motor.correr(["xdg-open", Quickshell.env("HOME")]) },
        papelera: { c: "carpetas", n: "Papelera", i: "user-trash-symbolic", f: () => Motor.correr(["xdg-open", "trash:///"]) },

        // Apagar y salir
        sesion: { c: "sesion", n: "Menú de apagado", i: "system-shutdown-symbolic", panel: "sesion", partes: ["bloquear", "suspender", "salir", "reiniciar", "apagar"] },
        bloquear: { c: "sesion", n: "Bloquear", i: "system-lock-screen-symbolic", f: () => { Motor.bloqueado = true; } },
        suspender: { c: "sesion", n: "Suspender", i: "weather-clear-night-symbolic", pregunta: true, f: () => Motor.suspender() },
        salir: { c: "sesion", n: "Cerrar sesión", i: "system-log-out-symbolic", pregunta: true, f: () => Motor.pedir("salir") },
        reiniciar: { c: "sesion", n: "Reiniciar", i: "system-reboot-symbolic", pregunta: true, f: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        apagar: { c: "sesion", n: "Apagar", i: "system-shutdown-symbolic", pregunta: true, f: () => Quickshell.execDetached(["systemctl", "poweroff"]) },

        // Adornos
        foto: { c: "adornos", n: "Foto", i: "image-x-generic-symbolic", tarjeta: "Foto", sinVidrio: true, varias: true, soloSuelta: true },
        separador: { c: "adornos", n: "Rayita que separa", i: "view-more-symbolic", barra: "BarraSeparador", varias: true, soloBarra: true },
        espacio: { c: "adornos", n: "Espacio vacío", i: "format-indent-more-symbolic", barra: "BarraEspacio", varias: true, soloBarra: true }
    })

    // "volumen", "app:brave-browser" o "nota:17…" (las que se repiten llevan un número atrás).
    function de(id: string): var {
        if (id.startsWith("app:")) {
            const a = DesktopEntries.byId(id.slice(4));
            return a ? { c: "programas", n: a.name, app: a.icon, f: () => Motor.pedir("abrir", { id: id.slice(4) }) } : null;
        }
        if (Complementos.es(id)) return Complementos.de(id);
        const c = cosas[id.split(":")[0]];
        if (!c) return null;
        if (c.ajuste) { const va = () => Motor.ajustes[c.ajuste] ?? c.viene; return Object.assign({ on: va, f: () => Motor.ajustar({ [c.ajuste]: !va() }) }, c); }
        return c.carpeta ? Object.assign({ f: () => Motor.correr(["sh", "-c", 'xdg-open "$(xdg-user-dir "$1")"', "horyzon", c.carpeta]) }, c) : c;
    }
    readonly property var programas: [...DesktopEntries.applications.values].filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(a => "app:" + a.id)
    function suyas(cat: string): var { return cat === "programas" ? programas : cat === "otros" ? Complementos.ids : Object.keys(cosas).filter(k => cosas[k].c === cat && (cosas[k].si?.() ?? true)); }
    function llano(t: string): string { return t.toLowerCase().replace(/[áéíóúü]/g, c => "aeiouu"["áéíóúü".indexOf(c)]); }
    function buscar(texto: string): var {
        const t = llano(texto.trim());
        return [...Object.keys(cosas).filter(k => cosas[k].si?.() ?? true), ...Complementos.ids, ...programas].filter(k => llano(de(k)?.n ?? "").includes(t));
    }
    function capturar(que: string): void { Motor.textoInicial = que; Motor.panel = "captura"; }
    function nuevo(id: string): string { return cosas[id]?.varias ? id + ":" + Date.now() : id; }
    function usar(id: string): void { const c = de(id); if (!c) return; if (c.f) c.f(); else Motor.alternarPanel(c.panel ?? "pieza:" + id); }
}
