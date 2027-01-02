// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: getting closer to one window, with a double click of the wheel or an action.
//!
//! The first click is held for a moment before the window gets it. Otherwise, getting closer to a
//! terminal would also paste into it, and getting closer to a browser would close a tab.

use std::time::Duration;

use smithay::desktop::Window;
use smithay::input::pointer::ButtonEvent;
use smithay::output;
use smithay::reexports::calloop::timer::{TimeoutAction, Timer};
use smithay::utils::{Logical, Point, SERIAL_COUNTER};

use crate::layout::LayoutElement as _;
use crate::niri::State;
use crate::window::mapped::MappedId;

const DOUBLE_CLICK: Duration = Duration::from_millis(250);
/// Moving the mouse further than this means that it is not a click.
const CLICK_DISTANCE: f64 = 6.;
/// How many times closer the desktop gets with each notch of the wheel.
pub const WHEEL_ZOOM: f64 = 1.25;
/// What libinput reports for one notch of the wheel, in degrees.
pub const WHEEL_NOTCH: f64 = 15.;
/// Contents are not rendered bigger than this, no matter how close the window is.
const MAX_SCALE: f64 = 4.;
/// The scale goes in quarters, so that it isn't rendered again for every small change.
const SCALE_STEPS: f64 = 4.;

/// A press of the wheel that the window didn't get yet.
#[derive(Debug)]
pub struct HeldClick {
    window: Window,
    press: ButtonEvent,
    release: Option<ButtonEvent>,
    pos: Point<f64, Logical>,
}

impl State {
    /// Gets closer to a window until it fills the screen, or goes back if it already does.
    pub fn toggle_window_zoom(&mut self, window: Option<&Window>) {
        if let Some(window) = window {
            self.niri.layout.activate_window(window);
        }
        let focused = self.niri.layout.focus().map(|mapped| mapped.window.clone());
        if focused.is_some_and(|window| self.look_at_on_canvas(&window)) {
            return;
        }

        let Some(output) = self.niri.layout.active_output().cloned() else {
            return;
        };
        let Some(monitor) = self.niri.layout.monitor_for_output(&output) else {
            return;
        };
        let Some(rect) = monitor.active_window_visual_rectangle() else {
            return;
        };
        let workspace = monitor.active_workspace_ref().id();
        let Some(id) = self.niri.layout.focus().map(|mapped| mapped.id()) else {
            return;
        };

        let geo = self.niri.global_space.output_geometry(&output).unwrap().to_f64();
        let pointer = self.niri.seat.get_pointer().unwrap().current_location();
        let size = geo.size;
        let zoom = &mut self.niri.desktop_zoom;
        let is_closer = zoom.toggle_window(&self.niri.clock, &output, size, workspace, id, rect);
        // What is seen follows the pointer, so it has to be there too.
        if is_closer && !rect.contains(pointer - geo.loc) {
            self.move_cursor(geo.loc + rect.loc + rect.size.downscale(2.).to_point());
        }
        self.niri.queue_redraw_all();
    }

    /// Whether getting closer to what is under the pointer would change anything.
    fn can_zoom_under_cursor(&self) -> Option<Window> {
        let niri = &self.niri;
        let pointer = niri.seat.get_pointer().unwrap();
        if pointer.is_grabbed()
            || niri.is_locked()
            || niri.screenshot_ui.is_open()
            || niri.window_mru_ui.is_open()
            || niri.layout.is_overview_open()
        {
            return None;
        }

        let mapped = niri.window_under_cursor()?;
        let output = niri.output_under_cursor()?;
        let size = niri.global_space.output_geometry(&output)?.size.to_f64();
        let workspace = niri.layout.monitor_for_output(&output)?.active_workspace_ref();
        let (tile, _, _) = workspace
            .tiles_with_render_positions()
            .find(|(tile, _, _)| tile.window().id() == mapped.id())?;
        let can = !workspace.floating().is_in_full_sight(&mapped.window)
            || niri.desktop_zoom.is_close_to(mapped.id())
            || crate::desktop_zoom::level_to_fit(size, tile.visual_size()).is_some();
        can.then(|| mapped.window.clone())
    }

    /// Takes a press of the wheel. Returns false if the window under the pointer should get it now.
    pub(super) fn hold_wheel_click(&mut self, press: ButtonEvent) -> bool {
        let window = self.can_zoom_under_cursor();
        let held = self.niri.held_wheel_click.take();

        if let Some(held) = held {
            if window.as_ref() == Some(&held.window) {
                self.niri.suppressed_buttons.insert(press.button);
                self.toggle_window_zoom(Some(&held.window));
                return true;
            }
            self.niri.held_wheel_click = Some(held);
            self.let_wheel_click_go();
        }

        let Some(window) = window else {
            return false;
        };
        self.niri.layout.activate_window(&window);
        self.niri.queue_redraw_all();

        let serial = press.serial;
        self.niri.held_wheel_click = Some(HeldClick {
            window,
            press,
            release: None,
            pos: self.niri.seat.get_pointer().unwrap().current_location(),
        });
        let timer = Timer::from_duration(DOUBLE_CLICK);
        let res = self.niri.event_loop.insert_source(timer, move |_, _, state| {
            let held = state.niri.held_wheel_click.as_ref();
            if held.is_some_and(|held| held.press.serial == serial) {
                state.let_wheel_click_go();
            }
            TimeoutAction::Drop
        });
        if let Err(err) = res {
            warn!("error waiting for a double click: {err:?}");
            self.let_wheel_click_go();
        }
        true
    }

    /// Takes the release that goes with the press that is being held, if any.
    pub(super) fn hold_wheel_release(&mut self, release: ButtonEvent) -> bool {
        match &mut self.niri.held_wheel_click {
            Some(held) if held.press.button == release.button => {
                held.release = Some(release);
                true
            }
            _ => false,
        }
    }

    /// Dragging with the wheel has to start right away.
    pub(super) fn wheel_click_moved(&mut self, pos: Point<f64, Logical>) {
        let held = self.niri.held_wheel_click.as_ref();
        let level = self.niri.desktop_zoom.level();
        if held.is_some_and(|held| {
            let off = pos - held.pos;
            held.release.is_none() && off.x.hypot(off.y) * level > CLICK_DISTANCE
        }) {
            self.let_wheel_click_go();
        }
    }

    /// Gives the click to the window: there was no second one.
    pub(super) fn let_wheel_click_go(&mut self) {
        let Some(held) = self.niri.held_wheel_click.take() else {
            return;
        };
        self.update_pointer_contents();
        let pointer = self.niri.seat.get_pointer().unwrap();
        for mut event in [Some(held.press), held.release].into_iter().flatten() {
            event.serial = SERIAL_COUNTER.next_serial();
            pointer.button(self, &event);
            pointer.frame(self);
        }
    }

    /// Makes the contents of the window that is being looked at from up close not be blurry.
    ///
    /// It gets asked to render them bigger. X11 windows can't, so they get as big as they are seen
    /// instead.
    pub fn refresh_zoomed_window_scale(&mut self) {
        let niri = &mut self.niri;
        let wanted = niri.desktop_zoom.close_window().and_then(|(id, output, level)| {
            let monitor = niri.layout.monitor_for_output(output)?;
            let tiles = monitor.active_workspace_ref().tiles_with_render_positions();
            let (tile, _, _) = { tiles }.find(|(tile, _, _)| tile.window().id() == id)?;
            if tile.window().is_x11() {
                return Some((id, level));
            }
            let base = output.current_scale().fractional_scale();
            let scale = (base * level * tile.resting_scale()).clamp(base, f64::max(base, MAX_SCALE));
            let scale = f64::max(base, (scale * SCALE_STEPS).round() / SCALE_STEPS);
            (scale != base).then_some((id, scale))
        });
        if niri.zoomed_window_scale == wanted {
            return;
        }

        let old = std::mem::replace(&mut niri.zoomed_window_scale, wanted);
        let old = old.map(|(id, _)| (id, None)).filter(|(id, _)| wanted.map(|w| w.0) != Some(*id));
        for (id, scale) in [old, wanted.map(|(id, scale)| (id, Some(scale)))].into_iter().flatten() {
            let Some((mapped, Some(output))) = niri.find_mapped_output_by_id(id) else {
                continue;
            };
            if mapped.is_x11() {
                let window = mapped.window.clone();
                niri.layout.enlarge_window(&window, scale.unwrap_or(1.));
                continue;
            }
            let scale = scale.map_or(output.current_scale(), output::Scale::Fractional);
            mapped.set_preferred_scale_transform(scale, output.current_transform());
        }
    }

    pub(super) fn toggle_window_zoom_by_id(&mut self, id: u64) {
        if let Some(window) = self.niri.find_window_by_id(MappedId::specific(id)) {
            self.toggle_window_zoom(Some(&window));
        }
    }

    /// What is seen at a place on the screen when the desktop is zoomed in.
    pub fn zoomed_location(&self, pos: Point<f64, Logical>) -> Point<f64, Logical> {
        let Some((output, pos_within_output)) = self.niri.output_under(pos) else {
            return pos;
        };
        let output_loc = pos - pos_within_output;
        output_loc + self.niri.desktop_zoom.from_screen(output, pos_within_output)
    }

    /// Zooms towards the pointer.
    pub fn zoom_desktop(&mut self, factor: f64) {
        let pointer = self.niri.seat.get_pointer().unwrap().current_location();
        let Some((output, pos)) = self.niri.output_under(pointer) else {
            return;
        };
        let output = output.clone();
        let Some(monitor) = self.niri.layout.monitor_for_output(&output) else {
            return;
        };
        let size = self.niri.global_space.output_geometry(&output).unwrap().size;
        self.niri.desktop_zoom.zoom_by(
            &self.niri.clock,
            &output,
            size.to_f64(),
            monitor.active_workspace_ref().id(),
            self.niri.layout.focus().map(|mapped| mapped.id()),
            pos,
            factor,
        );
        self.niri.queue_redraw_all();
    }

    /// The zoom is for moving around one workspace, anything else needs the whole screen.
    pub fn refresh_desktop_zoom(&mut self) {
        let Some(output) = self.niri.desktop_zoom.output().cloned() else {
            return;
        };

        let niri = &mut self.niri;
        let Some(monitor) = niri.layout.monitor_for_output(&output) else {
            niri.desktop_zoom.clear();
            return;
        };
        if niri.is_locked() || niri.screenshot_ui.is_open() {
            niri.desktop_zoom.clear();
            niri.queue_redraw_all();
            return;
        }

        if !niri.desktop_zoom.is_on(monitor.active_workspace_ref().id())
            || !niri.keyboard_focus.is_layout()
            || niri.layout.is_overview_open()
            || niri.window_mru_ui.is_open()
            || niri.exit_confirm_dialog.is_open()
        {
            niri.desktop_zoom.leave(&niri.clock);
            niri.queue_redraw(&output);
            return;
        }

        let pointer = niri.seat.get_pointer().unwrap().current_location();
        let output_loc = niri.global_space.output_geometry(&output).unwrap().loc;
        let pos = pointer - output_loc.to_f64();
        let window = niri.layout.focus().map(|mapped| mapped.id());
        let rect = monitor.active_window_visual_rectangle();
        if let Some(by) = niri.desktop_zoom.go_to(&niri.clock, window, rect, pos) {
            self.move_cursor(pointer + by);
            self.niri.queue_redraw(&output);
        } else if niri.output_under_cursor().as_ref() == Some(&output) {
            niri.desktop_zoom.follow(pos);
        }
    }
}
