// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: a column whose windows share the whole screen. See [`dwindle`](crate::layout::dwindle).

use std::cmp::max;
use std::iter::zip;

use niri_ipc::{ColumnDisplay, SizeChange};
use ordered_float::NotNan;
use smithay::utils::{Logical, Point, Rectangle, Size};

use super::{Column, ColumnWidth, ScrollingSpace};
use crate::layout::dwindle::{self, Side, Slot};
use crate::layout::tile::Tile;
use crate::layout::LayoutElement;
use crate::utils::transaction::Transaction;
use crate::utils::ResizeEdge;

impl<W: LayoutElement> ScrollingSpace<W> {
    pub(super) fn dwindle_column_idx(&self) -> Option<usize> {
        let active = self.active_column_idx;
        (0..self.columns.len())
            .filter(|idx| self.columns[*idx].is_dwindle())
            .min_by_key(|idx| idx.abs_diff(active))
    }

    /// Adds a tile into the dwindle column of this workspace, or if there isn't one, as usual.
    pub fn share_tile(
        &mut self,
        col_idx: Option<usize>,
        tile: Tile<W>,
        activate: bool,
        width: ColumnWidth,
        is_full_width: bool,
        anim: Option<niri_config::Animation>,
    ) {
        self.share_tile_next_to(col_idx, None, tile, activate, width, is_full_width, anim);
    }

    /// The same, taking the space from one of them, which doesn't have to be the active one.
    #[allow(clippy::too_many_arguments)]
    pub(super) fn share_tile_next_to(
        &mut self,
        col_idx: Option<usize>,
        next_to: Option<&W::Id>,
        tile: Tile<W>,
        activate: bool,
        width: ColumnWidth,
        is_full_width: bool,
        anim: Option<niri_config::Animation>,
    ) {
        let target = self.dwindle_column_idx();
        let is_normal = tile.window().pending_sizing_mode().is_normal();
        let Some(target) = target.filter(|_| is_normal) else {
            let id = tile.window().id().clone();
            self.add_tile(col_idx, tile, activate, width, is_full_width, anim);
            if let Some(target) = self.dwindle_column_idx() {
                // It opened fullscreen or maximized; it joins them when it stops being so.
                let tree = self.columns[target].dwindle.clone();
                let col = self.columns.iter_mut().find(|col| col.contains(&id));
                col.unwrap().came_from = (!is_normal).then_some(tree);
            }
            return;
        };

        let column = &self.columns[target];
        let idx = next_to.and_then(|id| column.position(id));
        let idx = idx.unwrap_or(column.active_tile_idx) + 1;
        self.add_tile_to_column(target, Some(idx), tile, activate);
    }

    /// The tile on that side of the active one, when they are in a dwindle column.
    fn dwindle_neighbor(&self, side: Side) -> Option<usize> {
        let column = self.active_column().filter(|col| col.is_dwindle())?;
        let places: Vec<_> = column.tiles.iter().map(Tile::place).collect();
        dwindle::neighbor(&places, column.active_tile_idx, side)
    }

    pub(super) fn focus_dwindle(&mut self, side: Side) -> bool {
        let idx = self.dwindle_neighbor(side);
        idx.is_some_and(|idx| self.columns[self.active_column_idx].activate_idx(idx))
    }

    pub(super) fn move_dwindle(&mut self, side: Side, focus: bool) -> bool {
        let Some(idx) = self.dwindle_neighbor(side) else {
            return false;
        };
        let column = &mut self.columns[self.active_column_idx];
        column.tiles.swap(column.active_tile_idx, idx);
        column.data.swap(column.active_tile_idx, idx);
        if focus {
            column.active_tile_idx = idx;
        }
        column.update_tile_sizes(true);
        true
    }

    /// See [`Slot::enlarge`].
    pub fn enlarge_window(&mut self, window: &W::Id, times: f64) -> bool {
        let Some(col) = self.columns.iter_mut().find(|col| col.contains(window)) else {
            return false;
        };
        let tile_idx = col.position(window).unwrap();
        col.tiles[tile_idx].set_enlarged(times);
        if col.is_dwindle() {
            col.update_tile_sizes(false);
        }
        true
    }

    /// Resizing a window can also make it stop being maximized, which changes the column at once.
    pub(super) fn settle_columns(&mut self) {
        for (data, column) in zip(&mut self.data, &self.columns) {
            data.update(column);
        }
        for col_idx in (0..self.columns.len()).rev() {
            self.return_to_dwindle(col_idx);
        }
    }

    /// Puts a window that is no longer fullscreen or maximized back in the place that it had.
    pub(super) fn return_to_dwindle(&mut self, col_idx: usize) {
        let col = &mut self.columns[col_idx];
        if !col.pending_sizing_mode().is_normal() {
            return;
        }
        let Some(tree) = col.came_from.take() else {
            return;
        };
        if col.tiles.len() > 1 {
            return;
        }
        let others = self.columns.iter().enumerate().filter(|(idx, _)| *idx != col_idx);
        let Some(target_idx) = others
            .filter(|(_, other)| other.is_dwindle())
            .map(|(idx, _)| idx)
            .min_by_key(|idx| idx.abs_diff(col_idx))
        else {
            return;
        };

        let id = self.columns[col_idx].tiles[0].window().id().clone();
        let was_active = self.active_column_idx == col_idx;
        if was_active && target_idx + 1 == col_idx {
            // Make sure the dwindle column is the one that gets activated.
            let offset = self.view_offset.stationary();
            self.activate_prev_column_on_removal.get_or_insert(offset);
        }
        let removed = self.remove_tile_by_idx(col_idx, 0, Transaction::new(), None);
        let target_idx = target_idx - usize::from(target_idx > col_idx);

        let target = &mut self.columns[target_idx];
        let before = tree.ids().into_iter().take_while(|other| *other != id);
        let after = before.filter_map(|other| target.position(&other)).last();
        target.dwindle = tree;
        let idx = after.map_or(0, |idx| idx + 1);
        self.add_tile_to_column(target_idx, Some(idx), removed.tile, was_active);
    }

    /// The size that a new window gets if it is going to share the screen.
    pub(super) fn new_dwindling_size(
        &self,
        display_mode: ColumnDisplay,
        border: niri_config::Border,
    ) -> Option<Size<i32, Logical>> {
        let dwindle = self.dwindle_column_idx();
        if dwindle.is_none() && !(self.is_empty() && display_mode.shares_screen()) {
            return None;
        }
        let gaps = self.options.layout.gaps;
        let place = dwindle.map(|idx| {
            let col = &self.columns[idx];
            let area = col.dwindle_area();
            let place = col.dwindle.place_after(area, gaps, col.active_tile_idx);
            Slot::new(place, Size::default(), area.size).size()
        });
        let mut size = place.unwrap_or(Size::from((
            self.working_area.size.w - gaps * 2.,
            self.working_area.size.h - gaps * 2.,
        )));
        if !border.off {
            size.w -= border.width * 2.;
            size.h -= border.width * 2.;
        }
        Some(Size::from((max(size.w as i32, 1), max(size.h as i32, 1))))
    }
}

impl<W: LayoutElement> Column<W> {
    /// Whether the windows of this column are arranged in a dwindle layout or a grid right now.
    pub fn is_dwindle(&self) -> bool {
        self.display_mode.shares_screen() && self.pending_sizing_mode().is_normal()
    }

    pub(super) fn dwindle_area(&self) -> Rectangle<f64, Logical> {
        let gaps = self.options.layout.gaps;
        let size = Size::from((
            f64::max(1., self.working_area.size.w - gaps * 2.),
            f64::max(1., self.working_area.size.h - gaps * 2.),
        ));
        Rectangle::new(Point::from((0., self.working_area.loc.y + gaps)), size)
    }

    pub(super) fn update_dwindle(&mut self, animate: bool, transaction: Transaction) {
        let ids: Vec<_> = self.tiles.iter().map(|tile| tile.window().id().clone()).collect();
        let area = self.dwindle_area();
        let is_grid = self.display_mode == ColumnDisplay::Grid;
        self.dwindle.sync(&ids, is_grid, area, self.options.layout.gaps);
        let places = self.dwindle.places(area, self.options.layout.gaps);
        for ((tile, data), place) in zip(zip(&mut self.tiles, &mut self.data), places) {
            // Round the edges rather than the size so that the gaps are all the same.
            let end = place.loc + place.size.to_point();
            let round = |point: Point<f64, Logical>| -> Point<f64, Logical> {
                point.to_physical_precise_round(self.scale).to_logical(self.scale)
            };
            let loc = round(place.loc);
            let size = round(end) - loc;
            let size = Size::from((f64::max(1., size.x), f64::max(1., size.y)));

            let min_size = tile.min_size_nonfullscreen();
            let mut slot = Slot::new(Rectangle::new(loc, size), min_size, area.size);
            slot.enlarge(tile.enlarged());
            let mut size = slot.size();
            let max_size = tile.max_size_nonfullscreen();
            if max_size.w > 0. {
                size.w = f64::min(size.w, max_size.w);
            }
            if max_size.h > 0. {
                size.h = f64::min(size.h, max_size.h);
            }

            tile.set_slot(Some(slot), animate);
            tile.request_tile_size(size, false, Some(transaction.clone()));
            data.update(tile);
        }
    }

    fn drag_dwindle(&mut self, tile_idx: usize, side: Side, by: f64) -> bool {
        let gaps = self.options.layout.gaps;
        self.dwindle.drag(self.dwindle_area(), gaps, tile_idx, side, by)
    }

    /// Makes a tile bigger by `change`, along the sides of `sides`.
    pub(super) fn resize_dwindle(&mut self, tile_idx: Option<usize>, change: SizeChange, sides: [Side; 2]) {
        let tile_idx = tile_idx.unwrap_or(self.active_tile_idx);
        let Some(place) = self.tiles[tile_idx].place() else {
            return;
        };
        let (len, full) = if sides[0] == Side::Left {
            (place.size.w, self.dwindle_area().size.w)
        } else {
            (place.size.h, self.dwindle_area().size.h)
        };
        let by = match change {
            SizeChange::SetFixed(px) => f64::from(px) - len,
            SizeChange::SetProportion(percent) => full * percent / 100. - len,
            SizeChange::AdjustFixed(px) => f64::from(px),
            SizeChange::AdjustProportion(percent) => full * percent / 100.,
        };
        let by = by.clamp(-full, full);
        if !self.drag_dwindle(tile_idx, sides[1], by) {
            self.drag_dwindle(tile_idx, sides[0], -by);
        }
        self.update_tile_sizes(true);
    }

    /// Which one it would be if it was dropped there. It takes half of the closest tile.
    pub(super) fn dwindle_drop_idx(&self, pos: Point<f64, Logical>) -> Option<usize> {
        if !self.is_dwindle() {
            return None;
        }
        let closest = |places: Vec<Rectangle<f64, Logical>>| {
            let places = places.into_iter().enumerate();
            let (idx, _) = places.min_by_key(|(_, place)| {
                let off = pos - pos.constrain(*place);
                NotNan::new(off.x.hypot(off.y)).unwrap()
            })?;
            Some(idx)
        };
        // In a grid, it gets the place that will be there.
        let gaps = self.options.layout.gaps;
        if let Some(places) = self.dwindle.grid_with_one_more(self.dwindle_area(), gaps) {
            return closest(places);
        }
        closest(self.tiles.iter().filter_map(Tile::place).collect()).map(|idx| idx + 1)
    }

    /// What to show while something is about to be dropped as the one number `tile_idx`.
    pub(super) fn dwindle_hint(&self, tile_idx: usize) -> Option<Rectangle<f64, Logical>> {
        if !self.is_dwindle() {
            return None;
        }
        let gaps = self.options.layout.gaps;
        if let Some(places) = self.dwindle.grid_with_one_more(self.dwindle_area(), gaps) {
            return Some(places[tile_idx]);
        }
        let mut half = self.tiles[tile_idx.checked_sub(1)?].place()?;
        if half.size.w > half.size.h {
            half.size.w = f64::max(1., (half.size.w - gaps) / 2.);
            half.loc.x += half.size.w + gaps;
        } else {
            half.size.h = f64::max(1., (half.size.h - gaps) / 2.);
            half.loc.y += half.size.h + gaps;
        }
        Some(half)
    }

    /// Moves the edges that are being dragged, from where they were when it began.
    pub(super) fn resize_dwindle_by_edges(
        &mut self,
        tile_idx: usize,
        edges: ResizeEdge,
        delta: Point<f64, Logical>,
    ) -> bool {
        if !self.is_dwindle() {
            return false;
        }
        if let Some(before) = &self.dwindle_before_resize {
            self.dwindle = before.clone();
        }
        for (edge, side, by) in [
            (ResizeEdge::LEFT, Side::Left, delta.x),
            (ResizeEdge::RIGHT, Side::Right, delta.x),
            (ResizeEdge::TOP, Side::Up, delta.y),
            (ResizeEdge::BOTTOM, Side::Down, delta.y),
        ] {
            if edges.contains(edge) {
                self.drag_dwindle(tile_idx, side, by);
            }
        }
        self.update_tile_sizes(false);
        true
    }
}
