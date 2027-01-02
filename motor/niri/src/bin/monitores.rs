// SPDX-License-Identifier: GPL-3.0-only
// El mismo niri, con monitores de mentira que se enchufan y se sacan. El niri que corre adentro de una ventana tiene una sola pantalla.
//   monitores -c niri.kdl ANCHOxALTO...     y por la entrada: "poner 2 1280x1024" o "sacar 2". Se llaman headless-1, headless-2…
use std::collections::HashMap;
use std::error::Error;
use std::time::Duration;
use std::{env, io, mem};

use calloop::generic::Generic;
use calloop::timer::{TimeoutAction, Timer};
use calloop::{EventLoop, Interest, Mode, PostAction};
use niri::niri::State;
use niri::render_helpers::{create_texture, RenderCtx, RenderTarget};
use niri::utils::spawning::{run_spawnserver, CHILD_DISPLAY, CHILD_ENV};
use niri::utils::{signals, watcher, xwayland};
use niri_config::{ConfigPath, OutputName};
use smithay::backend::allocator::Fourcc;
use smithay::backend::renderer::damage::OutputDamageTracker;
use smithay::backend::renderer::{Bind, Color32F};
use smithay::output::Output;
use smithay::reexports::wayland_server::Display;

/// Cada cuánto se dibujan las pantallas: unas 30 veces por segundo.
const CUADRO: Duration = Duration::from_millis(33);

fn medida(t: &str) -> Option<(u16, u16)> {
    let (a, b) = t.split_once('x')?;
    Some((a.parse().ok()?, b.parse().ok()?))
}

fn poner(s: &mut State, n: u8, m: (u16, u16)) {
    s.backend.headless().add_output(&mut s.niri, n, m);
    s.niri.ipc_outputs_changed = true;
}

fn sacar(s: &mut State, n: u8) {
    let nombre = format!("headless-{n}");
    let Some(o) = s.niri.global_space.outputs().find(|o| o.name() == nombre).cloned() else { return };
    s.niri.remove_output(&o);
    s.backend.ipc_outputs().lock().unwrap().retain(|_, x| x.name != nombre);
    s.niri.ipc_outputs_changed = true;
}

// Dibuja de verdad, aunque nadie lo mire: así cada programa se entera de en qué monitor está y sigue dibujando.
fn dibujar(s: &mut State, o: &Output, rastro: &mut OutputDamageTracker) {
    let niri = &mut s.niri;
    niri.update_render_elements(Some(o));
    let estados = s.backend.with_primary_renderer(|r| {
        let ctx = RenderCtx { renderer: &mut *r, target: RenderTarget::Output, xray: None };
        let partes = niri.render_to_vec(ctx, o, true);
        let mut hoja = create_texture(r, o.current_mode()?.size, Fourcc::Abgr8888).ok()?;
        let mut lienzo = r.bind(&mut hoja).ok()?;
        Some(rastro.render_output(r, &mut lienzo, 0, &partes, Color32F::BLACK).ok()?.states)
    });
    if let Some(Some(e)) = estados {
        niri.update_primary_scanout_output(o, &e);
    }
    niri.queue_redraw(o);
}

// Un renglón de la entrada.
fn atender(s: &mut State, l: &str) {
    match l.split_whitespace().collect::<Vec<_>>()[..] {
        ["poner", n, m] => if let (Ok(n), Some(m)) = (n.parse(), medida(m)) { poner(s, n, m) },
        ["sacar", n] => if let Ok(n) = n.parse() { sacar(s, n) },
        _ => eprintln!("no entiendo: {l}"),
    }
}

// Lo que niri arma en su propio "main", con pantallas de mentira en vez de las de verdad.
fn armar(vueltas: &EventLoop<'static, State>, archivo: &str, medidas: &[String]) -> Result<State, Box<dyn Error>> {
    let h = vueltas.handle();
    signals::listen(&h);
    let camino = ConfigPath::Explicit(archivo.into());
    let (_, leida) = camino.load_or_create();
    let mut config = leida.config.map_err(|e| format!("{e:?}"))?;
    *CHILD_ENV.write().unwrap() = mem::take(&mut config.environment);
    let mut s = State::new(config, h, vueltas.get_signal(), Display::new()?, true, true, false)?;
    s.backend.headless().add_renderer()?;
    env::set_var("WAYLAND_DISPLAY", s.niri.socket_name.as_deref().unwrap());
    if let Some(i) = &s.niri.ipc_server {
        env::set_var("NIRI_SOCKET", i.socket_path.as_deref().unwrap());
    }
    for (i, m) in medidas.iter().enumerate() {
        poner(&mut s, i as u8 + 1, medida(m).ok_or("medida mal escrita")?);
    }
    xwayland::satellite::setup(&mut s);
    if let Some(x) = &s.niri.satellite {
        *CHILD_DISPLAY.write().unwrap() = Some(x.display_name().to_owned());
    }
    watcher::setup(&mut s, &camino, leida.includes);
    Ok(s)
}

fn main() -> Result<(), Box<dyn Error>> {
    // Para abrir programas, niri se llama a sí mismo con este nombre.
    if env::args().next().is_some_and(|a| a == "niri-spawnserver") {
        return run_spawnserver().map_err(Into::into);
    }
    let args: Vec<String> = env::args().skip(1).collect();
    let [c, archivo, medidas @ ..] = &args[..] else { return Err("uso: monitores -c niri.kdl ANCHOxALTO...".into()) };
    if c != "-c" {
        return Err("falta -c".into());
    }
    signals::block_early()?;

    let mut vueltas = EventLoop::<State>::try_new()?;
    let mut s = armar(&vueltas, archivo, medidas)?;
    let h = vueltas.handle();
    h.insert_source(Generic::new(io::stdin(), Interest::READ, Mode::Level), |_, _, s: &mut State| {
        let mut l = String::new();
        if io::stdin().read_line(&mut l)? == 0 {
            return Ok(PostAction::Remove);
        }
        atender(s, &l);
        Ok(PostAction::Continue)
    })?;
    let mut rastros = HashMap::<String, OutputDamageTracker>::new();
    h.insert_source(Timer::immediate(), move |_, _, s| {
        for o in s.niri.global_space.outputs().cloned().collect::<Vec<_>>() {
            let r = rastros.entry(o.user_data().get::<OutputName>().unwrap().connector.clone()).or_insert_with(|| OutputDamageTracker::from_output(&o));
            dibujar(s, &o, r);
        }
        TimeoutAction::ToDuration(CUADRO)
    })?;
    vueltas.run(None, &mut s, |s| s.refresh_and_flush_clients())?;
    Ok(())
}
