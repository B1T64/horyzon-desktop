// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: moving around a workspace without borders (see `layout/canvas.rs`) with the mouse.
//!
//! Dragging only moves, it never gets closer or further: that is only for the wheel.

use smithay::desktop::Window;
use smithay::input::pointer::{
    AxisFrame, ButtonEvent, CursorIcon, CursorImageStatus, Focus, GestureHoldBeginEvent,
    GestureHoldEndEvent, GesturePinchBeginEvent, GesturePinchEndEvent, GesturePinchUpdateEvent,
    GestureSwipeBeginEvent, GestureSwipeEndEvent, GestureSwipeUpdateEvent,
    GrabStartData as PointerGrabStartData, MotionEvent, PointerGrab, PointerInnerHandle,
    RelativeMotionEvent,
};
use smithay::input::SeatHandler;
use smithay::utils::{Logical, Point, Serial};

use crate::layout::canvas::View;
use crate::layout::floating::FloatingSpace;
use crate::layout::workspace::WorkspaceId;
use crate::niri::State;
use crate::window::mapped::MappedId;
use crate::window::Mapped;

/// Moves what is seen of the plane or, from far away, one of its windows.
pub struct CanvasGrab {
    start_data: PointerGrabStartData<State>,
    last_location: Point<f64, Logical>,
    workspace: WorkspaceId,
    window: Option<Window>,
}

impl State {
    fn canvas_floating(&mut self, workspace: WorkspaceId) -> Option<&mut FloatingSpace<Mapped>> {
        let mut workspaces = self.niri.layout.workspaces_mut();
        let workspace = workspaces.find(|ws| ws.id() == workspace && ws.canvas().is_some())?;
        Some(workspace.floating_mut())
    }

    pub(super) fn set_workspace_canvas(&mut self, id: u64, on: bool) {
        let id = WorkspaceId::specific(id);
        let workspace = self.niri.layout.workspaces_mut().find(|ws| ws.id() == id);
        if let Some(workspace) = workspace {
            workspace.set_canvas(on);
            self.niri.queue_redraw_all();
        }
    }

    pub(super) fn place_windows_on_canvas(&mut self, id: u64, windows: &[(u64, f64, f64)]) {
        for (window, x, y) in windows {
            let Some(window) = self.niri.find_window_by_id(MappedId::specific(*window)) else {
                continue;
            };
            let Some(floating) = self.canvas_floating(WorkspaceId::specific(id)) else {
                return;
            };
            if x.is_finite() && y.is_finite() {
                floating.place_on_canvas(&window, Point::from((*x, *y)));
            }
        }
        self.niri.queue_redraw_all();
    }

    pub(super) fn set_canvas_view(&mut self, id: u64, view: View, animate: bool) {
        let is_finite = [view.pos.x, view.pos.y, view.zoom].iter().all(|v| v.is_finite());
        if let Some(floating) = self.canvas_floating(WorkspaceId::specific(id)) {
            if is_finite {
                floating.set_canvas_view(view, animate);
                self.niri.queue_redraw_all();
            }
        }
    }

    /// The plane under the pointer, and where on the screen the pointer is.
    fn canvas_under_cursor(&self) -> Option<(WorkspaceId, View, Point<f64, Logical>)> {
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
        let (output, pos) = niri.output_under(pointer.current_location())?;
        let monitor = niri.layout.monitor_for_output(output)?;
        if monitor.render_above_top_layer() {
            // There is a window filling the screen.
            return None;
        }
        let workspace = monitor.active_workspace_ref();
        Some((workspace.id(), workspace.canvas()?, pos))
    }

    /// Takes a press of the left button. Returns false if it isn't for moving around.
    pub(super) fn press_on_canvas(&mut self, button: u32, moves_view: bool, serial: Serial) -> bool {
        let Some((workspace, view, _)) = self.canvas_under_cursor() else {
            return false;
        };

        let mut window = None;
        if !moves_view {
            // From real size, windows are used as always.
            let mapped = self.niri.window_under_cursor().filter(|_| view.zoom != 1.);
            window = mapped.map(|mapped| mapped.window.clone());
            let floating = self.canvas_floating(workspace);
            if !floating.zip(window.as_ref()).is_some_and(|(f, window)| f.is_on_canvas(window)) {
                return false;
            }
        }
        if let Some(window) = &window {
            self.niri.layout.activate_window(window);
        }

        let pointer = self.niri.seat.get_pointer().unwrap();
        let location = pointer.current_location();
        let start_data = PointerGrabStartData { focus: None, button, location };
        let grab = CanvasGrab { start_data, last_location: location, workspace, window };
        pointer.set_grab(self, grab, serial, Focus::Clear);
        let icon = CursorImageStatus::Named(CursorIcon::Grabbing);
        self.niri.cursor_manager.set_cursor_image(icon);
        self.niri.queue_redraw_all();
        true
    }

    /// Gets closer or further with the wheel. Returns false if there is nothing to do here.
    pub(super) fn zoom_canvas(&mut self, factor: f64) -> bool {
        let Some((workspace, view, pos)) = self.canvas_under_cursor() else {
            return false;
        };
        if factor >= 1. && view.zoom == 1. {
            return false;
        }
        if let Some(floating) = self.canvas_floating(workspace) {
            floating.zoom_canvas(factor, pos);
            self.niri.queue_redraw_all();
        }
        true
    }

    /// Goes to a window of the plane, unless it is already whole on the screen and at real size.
    pub(super) fn look_at_on_canvas(&mut self, window: &Window) -> bool {
        let workspace = self.niri.layout.workspaces_mut().find(|ws| ws.has_window(window));
        let Some(workspace) = workspace.filter(|ws| ws.canvas().is_some()) else {
            return false;
        };
        let floating = workspace.floating_mut();
        if floating.is_in_full_sight(window) {
            return false;
        }
        floating.look_at(window);
        self.niri.queue_redraw_all();
        true
    }
}

impl PointerGrab<State> for CanvasGrab {
    fn motion(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        _focus: Option<(<State as SeatHandler>::PointerFocus, Point<f64, Logical>)>,
        event: &MotionEvent,
    ) {
        // While the grab is active, no client has pointer focus.
        handle.motion(data, None, event);

        let delta = event.location - self.last_location;
        self.last_location = event.location;
        let Some(floating) = data.canvas_floating(self.workspace) else {
            handle.unset_grab(self, data, event.serial, event.time, true);
            return;
        };
        match &self.window {
            Some(window) => floating.drag_on_canvas(window, delta),
            None => floating.drag_canvas(delta),
        }
        data.niri.queue_redraw_all();
    }

    fn relative_motion(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        _focus: Option<(<State as SeatHandler>::PointerFocus, Point<f64, Logical>)>,
        event: &RelativeMotionEvent,
    ) {
        handle.relative_motion(data, None, event);
    }

    fn button(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &ButtonEvent,
    ) {
        handle.button(data, event);

        if handle.current_pressed().is_empty() {
            handle.unset_grab(self, data, event.serial, event.time, true);
        }
    }

    fn axis(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        details: AxisFrame,
    ) {
        handle.axis(data, details);
    }

    fn frame(&mut self, data: &mut State, handle: &mut PointerInnerHandle<'_, State>) {
        handle.frame(data);
    }

    fn gesture_swipe_begin(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GestureSwipeBeginEvent,
    ) {
        handle.gesture_swipe_begin(data, event);
    }

    fn gesture_swipe_update(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GestureSwipeUpdateEvent,
    ) {
        handle.gesture_swipe_update(data, event);
    }

    fn gesture_swipe_end(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GestureSwipeEndEvent,
    ) {
        handle.gesture_swipe_end(data, event);
    }

    fn gesture_pinch_begin(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GesturePinchBeginEvent,
    ) {
        handle.gesture_pinch_begin(data, event);
    }

    fn gesture_pinch_update(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GesturePinchUpdateEvent,
    ) {
        handle.gesture_pinch_update(data, event);
    }

    fn gesture_pinch_end(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GesturePinchEndEvent,
    ) {
        handle.gesture_pinch_end(data, event);
    }

    fn gesture_hold_begin(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GestureHoldBeginEvent,
    ) {
        handle.gesture_hold_begin(data, event);
    }

    fn gesture_hold_end(
        &mut self,
        data: &mut State,
        handle: &mut PointerInnerHandle<'_, State>,
        event: &GestureHoldEndEvent,
    ) {
        handle.gesture_hold_end(data, event);
    }

    fn start_data(&self) -> &PointerGrabStartData<State> {
        &self.start_data
    }

    fn unset(&mut self, data: &mut State) {
        let icon = CursorImageStatus::default_named();
        data.niri.cursor_manager.set_cursor_image(icon);
    }
}
