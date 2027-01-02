// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: a workspace without borders. Its windows are on a plane bigger than the screen, and the
//! camera looks at a part of it.
//!
//! The idea of having it in niri, one workspace at a time and on top of the floating windows, is
//! from scarecrowgit's niri (GPL-3.0, branch `ashd`). The plane is from driftwm.
//!
//! There are three kinds of coordinates:
//! - on the plane, where a window stays when the camera moves;
//! - in the view: on the plane, but from the corner of what is seen. This is what the rest of niri
//!   uses for a workspace;
//! - on the screen: in the view, times the zoom.

use smithay::utils::{Logical, Point, Rectangle, Size};

use crate::animation::{Animation, Clock};

/// Further than this, nothing could be told apart.
pub const MIN_ZOOM: f64 = 0.1;
/// When getting closer: an almost real size would be blurry for nothing.
const SNAP_ZOOM: f64 = 0.97;

/// How far from the origin anything can be: some 500 screens. With much bigger numbers adding a few
/// pixels changes nothing, and some operations never end.
const FARTHEST: f64 = 1_000_000.;

pub fn within_reach(pos: Point<f64, Logical>) -> Point<f64, Logical> {
    Point::from((pos.x.clamp(-FARTHEST, FARTHEST), pos.y.clamp(-FARTHEST, FARTHEST)))
}

/// What is seen of the plane.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct View {
    /// The place on the plane that is at the top-left corner of the screen.
    pub pos: Point<f64, Logical>,
    /// 1 is real size, less is further.
    pub zoom: f64,
}

#[derive(Debug)]
pub struct Canvas {
    from: View,
    to: View,
    anim: Option<Animation>,
}

impl View {
    pub fn new(pos: Point<f64, Logical>, zoom: f64) -> Self {
        Self { pos: within_reach(pos), zoom: zoom.clamp(MIN_ZOOM, 1.) }
    }

    /// Gets closer or further. What is at `pos` of the screen stays there.
    pub fn zoomed(&self, factor: f64, pos: Point<f64, Logical>) -> Self {
        let zoom = self.zoom * factor;
        let zoom = if factor > 1. && zoom > SNAP_ZOOM { 1. } else { zoom };
        let mut view = Self::new(self.pos, zoom);
        view.pos = self.to_plane(pos) - pos.downscale(view.zoom);
        view
    }

    pub fn to_plane(&self, on_screen: Point<f64, Logical>) -> Point<f64, Logical> {
        self.pos + on_screen.downscale(self.zoom)
    }

    pub fn to_screen(&self, on_plane: Point<f64, Logical>) -> Point<f64, Logical> {
        (on_plane - self.pos).upscale(self.zoom)
    }

    pub fn rect(&self, size: Size<f64, Logical>) -> Rectangle<f64, Logical> {
        Rectangle::new(self.pos, size.downscale(self.zoom))
    }

    /// Stops right before losing sight of everything, so that there is always a way back.
    fn keep_in_sight(
        mut self,
        size: Size<f64, Logical>,
        content: Option<Rectangle<f64, Logical>>,
    ) -> Self {
        let Some(content) = content else {
            return self;
        };
        let seen = size.downscale(self.zoom);
        let end = content.loc + content.size.to_point();
        self.pos.x = self.pos.x.clamp(content.loc.x - seen.w, end.x);
        self.pos.y = self.pos.y.clamp(content.loc.y - seen.h, end.y);
        self
    }
}

impl Default for Canvas {
    fn default() -> Self {
        let view = View::new(Point::default(), 1.);
        Self { from: view, to: view, anim: None }
    }
}

impl Canvas {
    pub fn view(&self) -> View {
        let Some(anim) = &self.anim else {
            return self.to;
        };
        // What is seen grows and moves evenly: the way is straight.
        let mix = |from: f64, to: f64| from + (to - from) * anim.value();
        View {
            pos: Point::from((
                mix(self.from.pos.x, self.to.pos.x),
                mix(self.from.pos.y, self.to.pos.y),
            )),
            zoom: 1. / mix(1. / self.from.zoom, 1. / self.to.zoom),
        }
    }

    /// Where the camera is going, or where it already is.
    pub fn target(&self) -> View {
        self.to
    }

    pub fn go(
        &mut self,
        to: View,
        size: Size<f64, Logical>,
        content: Option<Rectangle<f64, Logical>>,
        anim: Option<(Clock, niri_config::Animation)>,
    ) {
        let to = to.keep_in_sight(size, content);
        self.from = self.view();
        self.to = to;
        self.anim = anim
            .filter(|_| self.from != to)
            .map(|(clock, config)| Animation::new(clock, 0., 1., 0., config));
    }

    pub fn advance_animations(&mut self) {
        self.anim.take_if(|anim| anim.is_done());
    }

    pub fn are_animations_ongoing(&self) -> bool {
        self.anim.is_some()
    }
}
