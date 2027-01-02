// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: where a window that shares the screen is drawn, and how small.

use smithay::utils::{Logical, Point, Rectangle, Scale, Size};

use crate::animation::{Animation, Clock};

/// Windows are not asked to be smaller than this, they are drawn smaller instead.
const READABLE: (f64, f64) = (640., 360.);
/// What gaps and borders may take from half of the screen, in logical pixels.
const HALF_MARGIN: f64 = 20.;
/// Places closer than this are the same one, in logical pixels.
const PLACE_TOLERANCE: f64 = 0.01;

/// Where a window is drawn, relative to its column.
#[derive(Debug)]
pub struct Slot {
    place: Rectangle<f64, Logical>,
    /// How many times bigger than its place the window is.
    shrink: f64,
    anim: Option<(Animation, Rectangle<f64, Logical>)>,
}

impl Slot {
    pub fn new(place: Rectangle<f64, Logical>, min_size: Size<f64, Logical>, area: Size<f64, Logical>) -> Self {
        // On a small screen, four windows still fit without shrinking them.
        let need_w = f64::max(f64::min(READABLE.0, area.w / 2. - HALF_MARGIN), min_size.w);
        let need_h = f64::max(f64::min(READABLE.1, area.h / 2. - HALF_MARGIN), min_size.h);
        let shrink = f64::max(need_w / place.size.w, need_h / place.size.h);
        Self {
            place,
            shrink: f64::max(1., shrink),
            anim: None,
        }
    }

    /// Makes the window at least that many times bigger than its place.
    pub fn enlarge(&mut self, times: f64) {
        self.shrink = f64::max(self.shrink, times);
    }

    pub fn place(&self) -> Rectangle<f64, Logical> {
        self.place
    }

    /// The size to ask the window for.
    pub fn size(&self) -> Size<f64, Logical> {
        self.place.size.upscale(self.shrink)
    }

    /// How much the contents are scaled when nothing moves.
    pub fn scale(&self) -> f64 {
        1. / self.shrink
    }

    pub fn is_same_place(&self, other: &Self) -> bool {
        let (a, b) = (self.place, other.place);
        (a.loc.x - b.loc.x).abs() < PLACE_TOLERANCE
            && (a.loc.y - b.loc.y).abs() < PLACE_TOLERANCE
            && (a.size.w - b.size.w).abs() < PLACE_TOLERANCE
            && (a.size.h - b.size.h).abs() < PLACE_TOLERANCE
    }

    pub fn take_animation(&mut self, other: &mut Self) {
        self.anim = other.anim.take();
    }

    pub fn animate_from(
        &mut self,
        from: Rectangle<f64, Logical>,
        clock: Clock,
        config: niri_config::Animation,
    ) {
        self.anim = Some((Animation::new(clock, 0., 1., 0., config), from));
    }

    pub fn is_animating(&self) -> bool {
        self.anim.is_some()
    }

    pub fn advance_animations(&mut self) {
        self.anim.take_if(|(anim, _)| anim.is_done());
    }

    /// The place on its way to where it goes.
    pub fn current(&self) -> Rectangle<f64, Logical> {
        let Some((anim, from)) = &self.anim else {
            return self.place;
        };
        let (to, t) = (self.place, anim.value());
        let mix = |a: f64, b: f64| a + (b - a) * t;
        Rectangle::new(
            Point::from((mix(from.loc.x, to.loc.x), mix(from.loc.y, to.loc.y))),
            Size::from((
                f64::max(1., mix(from.size.w, to.size.w)),
                f64::max(1., mix(from.size.h, to.size.h)),
            )),
        )
    }

    /// Where the contents go and how much they are scaled. While a window is still `resizing` it
    /// fills its place; after that it keeps its proportions, even if it ignored the size.
    pub fn contents(
        &self,
        size: Size<f64, Logical>,
        resizing: bool,
    ) -> (Point<f64, Logical>, Scale<f64>) {
        let now = self.current();
        let mut fill = (1., 1.);
        if !resizing {
            let fit = f64::min(self.place.size.w / size.w, self.place.size.h / size.h);
            let fit = f64::min(fit, 1. / self.shrink);
            if self.anim.is_none() {
                let free = now.size.to_point() - size.upscale(fit).to_point();
                return (now.loc + free.downscale(2.), Scale::from(fit));
            }
            fill = (size.w * fit / self.place.size.w, size.h * fit / self.place.size.h);
        }
        let seen = Size::<f64, Logical>::from((now.size.w * fill.0, now.size.h * fill.1));
        let loc = now.loc + (now.size.to_point() - seen.to_point()).downscale(2.);
        (loc, Scale::from((seen.w / size.w, seen.h / size.h)))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn small_places_shrink_the_window_and_keep_its_proportions() {
        let place = Rectangle::new(Point::new(10., 10.), Size::new(200., 100.));
        let slot = Slot::new(place, Size::new(0., 0.), Size::new(1600., 900.));
        assert_eq!(slot.size(), Size::new(720., 360.));
        assert_eq!(slot.contents(slot.size(), false), (place.loc, Scale::from(1. / 3.6)));

        // This one didn't obey.
        let (loc, scale) = slot.contents(Size::new(1440., 360.), false);
        assert_eq!(scale.x, scale.y);
        assert_eq!(loc, Point::new(10., 35.));
    }
}
