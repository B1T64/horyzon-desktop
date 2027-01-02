// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: a tile in a place of a dwindle column, where it may be drawn smaller than it is.

use smithay::utils::{Logical, Point, Rectangle, Scale, Size};

use super::Tile;
use crate::layout::dwindle::Slot;
use crate::layout::LayoutElement;

impl<W: LayoutElement> Tile<W> {
    /// The place of this tile in a dwindle column.
    pub fn place(&self) -> Option<Rectangle<f64, Logical>> {
        self.slot.as_ref().map(Slot::place)
    }

    /// Puts the tile in a place of a dwindle column, or takes it out of it.
    pub fn set_slot(&mut self, slot: Option<Slot>, animate: bool) {
        let Some(mut slot) = slot else {
            self.slot = None;
            return;
        };
        if let Some(mut old) = self.slot.take() {
            if slot.is_same_place(&old) {
                slot.take_animation(&mut old);
            } else if animate {
                let config = self.options.animations.window_movement.0;
                slot.animate_from(old.current(), self.clock.clone(), config);
            }
        }
        self.slot = Some(slot);
    }

    pub fn enlarged(&self) -> f64 {
        self.enlarged
    }

    pub fn set_enlarged(&mut self, times: f64) {
        self.enlarged = times;
    }

    pub fn animate_slot_from(&mut self, from: Rectangle<f64, Logical>) {
        let config = self.options.animations.window_movement.0;
        if let Some(slot) = &mut self.slot {
            slot.animate_from(from, self.clock.clone(), config);
        }
    }

    /// Where it is drawn and how much it is scaled.
    pub(super) fn contents(&self) -> Option<(Point<f64, Logical>, Scale<f64>)> {
        let slot = self.slot.as_ref()?;
        let size = self.tile_size();
        let resizing = self.tile_expected_or_current_size() != size;
        Some(slot.contents(size, resizing))
    }

    /// How much the tile is scaled to fit in its place.
    pub fn render_scale(&self) -> Scale<f64> {
        self.contents().map_or(Scale::from(1.), |(_, scale)| scale)
    }

    /// How much the tile is scaled once it stops moving.
    pub fn resting_scale(&self) -> f64 {
        self.slot.as_ref().map_or(1., Slot::scale)
    }

    /// Size of the tile on the screen.
    pub fn visual_size(&self) -> Size<f64, Logical> {
        self.place().map_or_else(|| self.tile_size(), |place| place.size)
    }

    /// The window geometry on the screen, relative to the tile.
    pub fn visual_window_rect(&self) -> Rectangle<f64, Logical> {
        let scale = self.render_scale();
        Rectangle::new(
            self.window_loc().upscale(scale),
            self.window_size().upscale(scale),
        )
    }
}
