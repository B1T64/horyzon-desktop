// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: the floating windows when their workspace has no borders (see `layout/canvas.rs`).

use smithay::utils::{Logical, Point, Rectangle};

use super::{Data, FloatingSpace};
use crate::layout::canvas::{Canvas, View};
use crate::layout::tile::Tile;
use crate::layout::{HitType, LayoutElement};

/// A new window doesn't completely cover the one that opened before it.
const CASCADE: f64 = 40.;
/// With this much of a window on the screen, the camera doesn't need to go look for it.
const ENOUGH_IN_SIGHT: f64 = 75.;

impl<W: LayoutElement> FloatingSpace<W> {
    pub fn canvas(&self) -> Option<&Canvas> {
        self.canvas.as_ref()
    }

    pub fn canvas_zoom(&self) -> f64 {
        self.canvas.as_ref().map_or(1., |canvas| canvas.view().zoom)
    }

    /// The place on the plane of the corner of what is seen, without half pixels: otherwise the
    /// windows would tremble when moving the view.
    pub(super) fn canvas_origin(&self) -> Point<f64, Logical> {
        let Some(canvas) = &self.canvas else {
            return Point::default();
        };
        let pos = canvas.view().pos;
        pos.to_physical_precise_round(self.scale).to_logical(self.scale)
    }

    /// The working area, where that tile is.
    pub(super) fn area_for(&self, tile: &Tile<W>) -> Rectangle<f64, Logical> {
        let canvas = self.canvas.as_ref().filter(|_| tile.is_on_canvas);
        let area = self.working_area;
        canvas.map_or(area, |canvas| {
            let view = canvas.target();
            Rectangle::new(view.to_plane(area.loc), area.size.downscale(view.zoom))
        })
    }

    /// From where the tile is to the screen.
    pub fn to_screen(
        &self,
        tile: &Tile<W>,
        rect: Rectangle<f64, Logical>,
    ) -> Rectangle<f64, Logical> {
        let canvas = self.canvas.as_ref().filter(|_| tile.is_on_canvas);
        canvas.map_or(rect, |canvas| {
            let view = canvas.target();
            Rectangle::new(view.to_screen(rect.loc), rect.size.upscale(view.zoom))
        })
    }

    /// From the screen to where the tile is, or is about to be.
    pub fn from_screen(&self, tile: &Tile<W>, pos: Point<f64, Logical>) -> Point<f64, Logical> {
        let canvas = self.canvas.as_ref().filter(|_| tile.is_on_canvas);
        canvas.map_or(pos, |canvas| canvas.target().to_plane(pos))
    }

    pub(super) fn cascade(
        &self,
        tile: &Tile<W>,
        mut pos: Point<f64, Logical>,
    ) -> Point<f64, Logical> {
        let taken = |pos: Point<f64, Logical>| {
            let near = |d: &Data| {
                let off = d.logical_pos - pos;
                d.is_unbounded && off.x.abs() < CASCADE / 2. && off.y.abs() < CASCADE / 2.
            };
            self.data.iter().any(near)
        };
        while tile.is_on_canvas && taken(pos) {
            pos += Point::from((CASCADE, CASCADE));
        }
        pos
    }

    /// Everything that is on the plane.
    fn canvas_content(&self) -> Option<Rectangle<f64, Logical>> {
        let on_canvas = self.data.iter().filter(|d| d.is_unbounded);
        on_canvas.map(|d| Rectangle::new(d.logical_pos, d.size)).reduce(|a, b| a.merge(b))
    }

    /// Turns the plane on or off. The windows that were already floating stay on the screen.
    pub fn set_canvas(&mut self, on: bool) {
        if self.canvas.is_some() == on {
            return;
        }
        for idx in 0..self.tiles.len() {
            self.move_to_canvas(idx, false);
        }
        self.canvas = on.then(Canvas::default);
    }

    /// Sends a window from the screen to the plane, or back, without moving it.
    fn move_to_canvas(&mut self, idx: usize, on: bool) {
        let pos = Rectangle::new(self.data[idx].logical_pos, self.data[idx].size);
        let pos = self.to_screen(&self.tiles[idx], pos).loc;
        self.tiles[idx].is_on_canvas = on;
        let pos = self.from_screen(&self.tiles[idx], pos);
        let data = &mut self.data[idx];
        data.is_unbounded = on;
        data.set_logical_pos(pos);
    }

    pub fn set_window_on_canvas(&mut self, id: &W::Id, on: bool) {
        if let Some(idx) = self.idx_of(id).filter(|_| self.canvas.is_some()) {
            self.move_to_canvas(idx, on);
            self.tiles[idx].returns_to_tiling = on;
        }
    }

    /// Dialogs go with the window that opened them.
    pub fn is_parent_on_canvas(&self, window: &W) -> bool {
        let mut on_canvas = self.tiles.iter().filter(|tile| tile.is_on_canvas);
        on_canvas.any(|tile| window.is_child_of(tile.window()))
    }

    pub fn set_canvas_view(&mut self, view: View, animate: bool) {
        let content = self.canvas_content();
        let config = self.options.animations.window_movement.0;
        let anim = animate.then(|| (self.clock.clone(), config));
        if let Some(canvas) = &mut self.canvas {
            canvas.go(view, self.view_size, content, anim);
        }
    }

    /// Moves the view along with the mouse; `delta` is on the screen.
    pub fn drag_canvas(&mut self, delta: Point<f64, Logical>) {
        if let Some(canvas) = &self.canvas {
            let view = canvas.view();
            let view = View::new(view.pos - delta.downscale(view.zoom), view.zoom);
            self.set_canvas_view(view, false);
        }
    }

    /// Gets closer or further, never closer than real size.
    pub fn zoom_canvas(&mut self, factor: f64, pos: Point<f64, Logical>) {
        if let Some(canvas) = &self.canvas {
            let view = canvas.target().zoomed(factor, pos);
            self.set_canvas_view(view, true);
        }
    }

    fn idx_on_canvas(&self, id: &W::Id) -> Option<usize> {
        self.idx_of(id).filter(|idx| self.data[*idx].is_unbounded)
    }

    /// Without animating: whoever asks is dragging it.
    pub fn place_on_canvas(&mut self, id: &W::Id, pos: Point<f64, Logical>) {
        if let Some(idx) = self.idx_on_canvas(id) {
            self.move_to(idx, pos, false);
        }
    }

    pub fn is_on_canvas(&self, id: &W::Id) -> bool {
        self.idx_on_canvas(id).is_some()
    }

    /// Takes the camera to a window, at real size.
    pub fn look_at(&mut self, id: &W::Id) {
        if let Some(idx) = self.idx_on_canvas(id) {
            self.center_canvas(idx, 1.);
        }
    }

    fn center_canvas(&mut self, idx: usize, zoom: f64) {
        let area = self.working_area;
        let center = area.loc + area.size.downscale(2.).to_point();
        let size = self.data[idx].size;
        // If it doesn't fit, its title is what has to be seen.
        let hidden = |size: f64, area: f64| ((size * zoom - area) / 2.).max(0.) / zoom;
        let hidden = Point::from((hidden(size.w, area.size.w), hidden(size.h, area.size.h)));
        let pos = self.data[idx].center() - hidden - center.downscale(zoom);
        self.set_canvas_view(View::new(pos, zoom), true);
    }

    /// Whether all of a window is on the screen and at real size.
    pub fn is_in_full_sight(&self, id: &W::Id) -> bool {
        let (Some(canvas), Some(idx)) = (&self.canvas, self.idx_on_canvas(id)) else {
            return true;
        };
        let data = &self.data[idx];
        let rect = Rectangle::new(data.logical_pos, data.size);
        let view = canvas.target();
        view.zoom == 1. && view.rect(self.view_size).contains_rect(rect)
    }

    /// Goes to look for the active window if there is almost nothing of it on the screen.
    pub(super) fn bring_active_into_sight(&mut self) {
        let Some(canvas) = &self.canvas else {
            return;
        };
        let Some(idx) = self.active_window_id.as_ref().and_then(|id| self.idx_on_canvas(id)) else {
            return;
        };
        let data = &self.data[idx];
        let rect = Rectangle::new(data.logical_pos, data.size);
        let zoom = canvas.target().zoom;
        let seen = self.area_for(&self.tiles[idx]).intersection(rect).unwrap_or_default().size;
        let enough = |seen: f64, all: f64| seen >= f64::min(all / 4., ENOUGH_IN_SIGHT / zoom);
        if !enough(seen.w, rect.size.w) || !enough(seen.h, rect.size.h) {
            self.center_canvas(idx, zoom);
        }
    }

    /// Moves a window along with the mouse; `delta` is on the screen.
    pub fn drag_on_canvas(&mut self, id: &W::Id, delta: Point<f64, Logical>) {
        let by = delta.downscale(self.canvas_zoom());
        if let Some(idx) = self.idx_on_canvas(id) {
            self.move_to(idx, self.data[idx].logical_pos + by, false);
        }
    }

    pub fn window_under(&self, pos: Point<f64, Logical>) -> Option<(&W, HitType)> {
        let hit = |(tile, tile_pos)| HitType::hit_tile(tile, tile_pos, pos);
        if let Some(hit) = self.tiles_in_order(false).find_map(hit) {
            return Some(hit);
        }

        let zoom = self.canvas_zoom();
        let pos = pos.downscale(zoom);
        let hit = |(tile, tile_pos)| HitType::hit_tile(tile, tile_pos, pos);
        let (window, hit) = self.tiles_in_order(true).find_map(hit)?;
        // From far away the windows can be moved around, but not used: a click wouldn't land where
        // the window thinks it did.
        Some((window, if zoom == 1. { hit } else { hit.to_activate() }))
    }
}
