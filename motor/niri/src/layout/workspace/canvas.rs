// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: a workspace whose windows are on a plane without borders (see `layout/canvas.rs`).
//!
//! All of its windows are in the floating layout, except for those that fill the screen: these leave
//! the plane and come back to their place afterwards.

use std::mem;

use smithay::utils::Rectangle;

use super::Workspace;
use crate::layout::canvas::View;
use crate::layout::floating::FloatingSpace;
use crate::layout::scrolling::Column;
use crate::layout::tile::Tile;
use crate::layout::{LayoutElement, RemovedTile};
use crate::utils::transaction::Transaction;

impl<W: LayoutElement> Workspace<W> {
    /// What is seen of the plane, if this workspace has no borders.
    pub fn canvas(&self) -> Option<View> {
        self.floating.canvas().map(|canvas| canvas.view())
    }

    pub fn set_canvas(&mut self, on: bool) {
        if self.canvas().is_some() == on {
            return;
        }

        let active = self.active_window().map(|window| window.id().clone());
        if on {
            self.floating.set_canvas(true);
            self.move_tiled_to_canvas();
        } else {
            self.leave_canvas();
        }
        if let Some(id) = active {
            self.activate_window(&id);
        }
    }

    /// Windows that are tiled go to the plane, without moving or changing size.
    pub(super) fn move_tiled_to_canvas(&mut self) {
        if self.canvas().is_none() {
            return;
        }

        let mut places = Vec::new();
        for (tile, pos, _) in self.scrolling.tiles_with_render_positions() {
            let window = tile.window();
            if window.pending_sizing_mode().is_normal() {
                places.push((window.id().clone(), pos - tile.render_offset(), window.expected_size()));
            }
        }
        // The size has to be noted before: the ones that stay take the space of the one that leaves.
        for (id, pos, size) in places {
            let RemovedTile { mut tile, .. } = self.scrolling.remove_tile(&id, Transaction::new());
            tile.returns_to_tiling = true;
            tile.is_on_canvas = true;
            let pos = self.floating.from_screen(&tile, pos);
            tile.floating_pos = Some(self.floating.logical_to_size_frac(pos));
            tile.floating_window_size = size;
            self.floating.add_tile(tile, false);
        }
        self.update_focus_floating_tiling_after_removing(false);

        for tile in self.scrolling.tiles_mut() {
            if !mem::replace(&mut tile.restore_to_floating, true) {
                tile.returns_to_tiling = true;
                tile.is_on_canvas = true;
                tile.floating_pos = None;
            }
        }
    }

    fn leave_canvas(&mut self) {
        let mut tiled = Vec::new();
        for (tile, pos) in self.floating.tiles_with_offsets() {
            if tile.returns_to_tiling {
                tiled.push((pos.x, pos.y, tile.window().id().clone()));
            }
        }
        // From left to right, they end up close to where they were.
        tiled.sort_by(|a, b| a.0.total_cmp(&b.0).then(a.1.total_cmp(&b.1)));

        self.floating.set_canvas(false);
        for (_, _, id) in tiled {
            let RemovedTile { mut tile, width, .. } = self.floating.remove_tile(&id);
            tile.returns_to_tiling = false;
            self.scrolling.share_tile(None, tile, true, width, false, None);
        }
        self.update_focus_floating_tiling_after_removing(true);

        for tile in self.scrolling.tiles_mut() {
            tile.restore_to_floating &= !mem::take(&mut tile.returns_to_tiling);
            tile.is_on_canvas = false;
        }
    }

    /// Gets a tile that comes from somewhere else ready. Returns whether it has to float.
    pub(super) fn adopt_tile(&self, tile: &mut Tile<W>, is_floating: bool) -> bool {
        let is_tiled = mem::take(&mut tile.returns_to_tiling);
        let is_floating = is_floating && !is_tiled;
        if self.canvas().is_none() {
            return is_floating;
        }
        // The ones that float by themselves stay on the screen: the video of the browser, a calculator.
        tile.returns_to_tiling = !is_floating;
        tile.is_on_canvas = !is_floating || self.floating.is_parent_on_canvas(tile.window());
        tile.floating_pos = tile.floating_pos.map(|pos| {
            let pos = self.floating.scale_by_working_area(pos);
            self.floating.logical_to_size_frac(self.floating.from_screen(tile, pos))
        });
        true
    }

    /// Anywhere else, positions are on the screen.
    pub(super) fn give_tile_away(&self, tile: &mut Tile<W>) {
        tile.floating_pos = tile.floating_pos.map(|pos| {
            let pos = self.floating.scale_by_working_area(pos);
            let pos = Rectangle::new(pos, tile.tile_size());
            self.floating.logical_to_size_frac(self.floating.to_screen(tile, pos).loc)
        });
        tile.is_on_canvas = false;
    }

    pub(super) fn give_column_away(&self, column: &mut Column<W>) {
        if self.canvas().is_none() {
            return;
        }
        for (tile, _) in column.tiles_mut() {
            self.give_tile_away(tile);
            tile.restore_to_floating &= !mem::take(&mut tile.returns_to_tiling);
        }
    }

    pub(super) fn set_window_on_canvas(&mut self, id: Option<&W::Id>, on: bool) {
        let active = self.active_window().map(|window| window.id().clone());
        if let Some(id) = id.cloned().or(active) {
            self.floating.set_window_on_canvas(&id, on);
        }
    }

    /// Without borders, a window that floats is one that doesn't leave the screen.
    pub fn toggle_window_on_canvas(&mut self, id: Option<&W::Id>) {
        let active = self.active_window().map(|window| window.id().clone());
        if let Some(id) = id.cloned().or(active) {
            self.floating.set_window_on_canvas(&id, !self.floating.is_on_canvas(&id));
        }
    }

    pub fn floating_mut(&mut self) -> &mut FloatingSpace<W> {
        &mut self.floating
    }
}
