// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: getting closer to a part of the desktop, and moving around it.
//!
//! The finished picture is scaled as a whole, like the zoom in Hyprland and KWin. Everything else,
//! including the pointer, stays in regular desktop coordinates, so clicks, drags and menus don't
//! need to know about it. It is one camera on one output: its position is described by a point of
//! the desktop (`anchor`) and the place on the screen where that point is seen (`on_screen`).

use smithay::backend::renderer::element::utils::{
    Relocate, RelocateRenderElement, RescaleRenderElement,
};
use smithay::output::Output;
use smithay::utils::{Logical, Point, Rectangle, Size};

use crate::animation::{Animation, Clock, Curve};
use crate::layout::workspace::WorkspaceId;
use crate::niri::OutputRenderElements;
use crate::niri_render_elements;
use crate::render_helpers::renderer::NiriRenderer;
use crate::window::mapped::MappedId;

/// As close as the wheel gets.
const MAX_LEVEL: f64 = 12.;
/// Below this it is as good as not zoomed, so it goes back to the whole desktop.
const MIN_LEVEL: f64 = 1.05;
/// Two levels closer than this are the same one.
const LEVEL_TOLERANCE: f64 = 0.01;
const DURATION_MS: u64 = 180;
/// To look at one window, no matter how small it is.
const MAX_WINDOW_LEVEL: f64 = 40.;
/// Part of the screen that the window takes then.
const WINDOW_FILL: f64 = 0.97;
/// A window that would grow less than this already fills the screen.
const MIN_WINDOW_LEVEL: f64 = 1.1;

niri_render_elements! {
    ZoomRenderElement<R> => {
        Plain = OutputRenderElements<R>,
        Zoomed = RelocateRenderElement<RescaleRenderElement<OutputRenderElements<R>>>,
    }
}

#[derive(Debug)]
struct Camera {
    output: Output,
    size: Size<f64, Logical>,
    workspace: WorkspaceId,
    window: Option<MappedId>,
    /// Whether the camera is looking at only that window.
    is_close: bool,
    anchor: Point<f64, Logical>,
    on_screen: Point<f64, Logical>,
    level: Animation,
    /// What is left of the way to where the camera was sent.
    slide: Option<(Animation, Point<f64, Logical>)>,
}

#[derive(Debug, Default)]
pub struct DesktopZoom {
    camera: Option<Camera>,
    /// The button that is moving the desktop.
    press: Option<u32>,
}

/// How much closer a window of that size has to be to fill the screen, unless it already does.
pub fn level_to_fit(screen: Size<f64, Logical>, window: Size<f64, Logical>) -> Option<f64> {
    let level = f64::min(screen.w / window.w, screen.h / window.h) * WINDOW_FILL;
    (level > MIN_WINDOW_LEVEL).then_some(level.min(MAX_WINDOW_LEVEL))
}

impl Camera {
    /// Top-left corner of what is seen, without the slide.
    fn origin(&self) -> Point<f64, Logical> {
        let level = self.level.value();
        let max = self.size.downscale(level);
        let origin = self.anchor - self.on_screen.downscale(level);
        Point::from((
            origin.x.clamp(0., (self.size.w - max.w).max(0.)),
            origin.y.clamp(0., (self.size.h - max.h).max(0.)),
        ))
    }

    fn view(&self) -> Rectangle<f64, Logical> {
        Rectangle::new(self.origin(), self.size.downscale(self.level.value()))
    }

    fn seen_origin(&self) -> Point<f64, Logical> {
        let slide = self.slide.as_ref();
        self.origin() + slide.map_or(Point::default(), |(anim, by)| by.upscale(anim.value()))
    }

    /// Moves the view, stopping at the edges of the desktop.
    fn shift(&mut self, by: Point<f64, Logical>) {
        let level = self.level.value();
        self.on_screen -= by.upscale(level);
        self.on_screen = (self.anchor - self.origin()).upscale(level);
    }

    /// Goes to look at `rect` from up close, in a straight line.
    fn fit(&mut self, clock: &Clock, rect: Rectangle<f64, Logical>, to: f64) {
        let (from, start) = (self.level.value(), self.seen_origin());
        self.slide = None;

        let center = rect.loc + rect.size.downscale(2.).to_point();
        let view = self.size.downscale(to);
        let end = center - view.downscale(2.).to_point();
        let end = Point::<f64, Logical>::from((
            end.x.clamp(0., (self.size.w - view.w).max(0.)),
            end.y.clamp(0., (self.size.h - view.h).max(0.)),
        ));

        if (from - to).abs() < LEVEL_TOLERANCE {
            self.anchor = end;
            self.on_screen = Point::default();
            let anim = Animation::ease(clock.clone(), 1., 0., 0., DURATION_MS, Curve::EaseOutCubic);
            self.slide = Some((anim, start - end));
        } else {
            // The point that is in the same place of the screen before and after.
            self.anchor = (start.upscale(from) - end.upscale(to)).downscale(from - to);
            self.on_screen = (self.anchor - start).upscale(from);
        }
        self.animate(clock, to);
    }

    fn animate(&mut self, clock: &Clock, to: f64) {
        let from = self.level.value();
        self.level = Animation::ease(clock.clone(), from, to, 0., DURATION_MS, Curve::EaseOutCubic);
    }
}

impl DesktopZoom {
    pub fn output(&self) -> Option<&Output> {
        self.camera.as_ref().map(|c| &c.output)
    }

    pub fn level_on(&self, output: Option<&Output>) -> f64 {
        let camera = self.camera.as_ref().filter(|c| Some(&c.output) == output);
        camera.map_or(1., |c| c.level.value())
    }

    pub fn level(&self) -> f64 {
        self.camera.as_ref().map_or(1., |c| c.level.value())
    }

    pub fn is_close_to(&self, window: MappedId) -> bool {
        self.close_window().is_some_and(|(id, _, _)| id == window)
    }

    /// The window that is being looked at from up close, and how close.
    pub fn close_window(&self) -> Option<(MappedId, &Output, f64)> {
        let camera = self.camera.as_ref()?;
        let level = camera.level.to();
        let id = camera.window.filter(|_| camera.is_close && level > 1.)?;
        Some((id, &camera.output, level))
    }

    /// Gets closer to a window until it fills the screen, or goes back if it was already there.
    /// Returns whether it got closer.
    pub fn toggle_window(
        &mut self,
        clock: &Clock,
        output: &Output,
        size: Size<f64, Logical>,
        workspace: WorkspaceId,
        window: MappedId,
        rect: Rectangle<f64, Logical>,
    ) -> bool {
        let level = level_to_fit(size, rect.size);
        let Some(level) = level.filter(|_| !self.is_close_to(window)) else {
            self.leave(clock);
            return false;
        };

        self.camera.take_if(|c| c.output != *output);
        let camera = self.camera.get_or_insert_with(|| Camera {
            output: output.clone(),
            size,
            workspace,
            window: None,
            is_close: true,
            anchor: Point::default(),
            on_screen: Point::default(),
            level: Animation::ease(clock.clone(), 1., 1., 0., 0, Curve::EaseOutCubic),
            slide: None,
        });
        camera.window = Some(window);
        camera.is_close = true;
        camera.fit(clock, rect, level);
        true
    }

    pub fn is_dragging(&self) -> bool {
        self.press.is_some()
    }

    /// Converts a place on the screen to a place on the desktop, both relative to the output.
    pub fn from_screen(&self, output: &Output, pos: Point<f64, Logical>) -> Point<f64, Logical> {
        match self.camera.as_ref().filter(|c| c.output == *output) {
            Some(camera) => camera.seen_origin() + pos.downscale(camera.level.value()),
            None => pos,
        }
    }

    /// Multiplies the zoom, keeping `pos` in the same place on the screen.
    pub fn zoom_by(
        &mut self,
        clock: &Clock,
        output: &Output,
        size: Size<f64, Logical>,
        workspace: WorkspaceId,
        window: Option<MappedId>,
        pos: Point<f64, Logical>,
        factor: f64,
    ) {
        if self.camera.as_ref().is_some_and(|c| c.output != *output) {
            self.camera = None;
        }
        if self.camera.is_none() && factor <= 1. {
            return;
        }

        let camera = self.camera.get_or_insert_with(|| Camera {
            output: output.clone(),
            size,
            workspace,
            window,
            is_close: false,
            anchor: pos,
            on_screen: pos,
            level: Animation::ease(clock.clone(), 1., 1., 0., 0, Curve::EaseOutCubic),
            slide: None,
        });

        camera.is_close = false;
        camera.on_screen = (pos - camera.origin()).upscale(camera.level.value());
        camera.anchor = pos;
        let mut to = (camera.level.to() * factor).min(MAX_LEVEL);
        if to < MIN_LEVEL {
            to = 1.;
        }
        camera.animate(clock, to);
    }

    /// Goes back to seeing the whole desktop.
    pub fn leave(&mut self, clock: &Clock) {
        self.press = None;
        if let Some(camera) = self.camera.as_mut().filter(|c| c.level.to() != 1.) {
            camera.animate(clock, 1.);
        }
    }

    pub fn clear(&mut self) {
        *self = Self::default();
    }

    /// Starts moving the desktop with the mouse, if it is up close: otherwise there is nowhere to go.
    pub fn press(&mut self, button: u32) -> bool {
        let is_close = self.camera.as_ref().is_some_and(|c| c.level.to() > 1.);
        self.press = is_close.then_some(button);
        is_close
    }

    /// Returns whether the button was the one moving the desktop.
    pub fn release(&mut self, button: u32) -> bool {
        self.press.take_if(|press| *press == button).is_some()
    }

    /// Moves the desktop along with the mouse; `delta` is in desktop coordinates.
    pub fn drag(&mut self, delta: Point<f64, Logical>) {
        let Some(camera) = &mut self.camera else {
            return;
        };
        camera.is_close = false;
        camera.shift(Point::default() - delta);
    }

    /// Makes the view follow the pointer when it goes past the edge.
    pub fn follow(&mut self, pos: Point<f64, Logical>) {
        let Some(camera) = &mut self.camera else {
            return;
        };
        if camera.is_close && !camera.level.is_done() {
            // It is already going where the pointer is.
            return;
        }
        let view = camera.view();
        let past = |pos: f64, start: f64, len: f64| (pos - start).min(0.) + (pos - start - len).max(0.);
        let by = Point::from((
            past(pos.x, view.loc.x, view.size.w),
            past(pos.y, view.loc.y, view.size.h),
        ));
        if by != Point::default() {
            camera.shift(by);
        }
    }

    /// Whether the desktop in front of the camera is still the same.
    pub fn is_on(&self, workspace: WorkspaceId) -> bool {
        self.camera.as_ref().is_some_and(|c| c.workspace == workspace)
    }

    /// Goes to a window that got the focus from the keyboard. Returns how much the view moved.
    pub fn go_to(
        &mut self,
        clock: &Clock,
        window: Option<MappedId>,
        rect: Option<Rectangle<f64, Logical>>,
        pos: Point<f64, Logical>,
    ) -> Option<Point<f64, Logical>> {
        let camera = self.camera.as_mut()?;
        if camera.window == window {
            return None;
        }
        camera.window = window;

        let rect = rect?;
        if camera.is_close && camera.level.to() > 1. && !rect.contains(pos) {
            match level_to_fit(camera.size, rect.size) {
                Some(level) => camera.fit(clock, rect, level),
                None => camera.animate(clock, 1.),
            }
            return Some(rect.loc + rect.size.downscale(2.).to_point() - pos);
        }
        if camera.level.to() == 1. || rect.contains(pos) || camera.view().contains_rect(rect) {
            return None;
        }

        let seen = camera.seen_origin();
        let before = camera.origin();
        let center = |r: Rectangle<f64, Logical>| r.loc + r.size.downscale(2.).to_point();
        camera.shift(center(rect) - center(camera.view()));
        let anim = Animation::ease(clock.clone(), 1., 0., 0., DURATION_MS, Curve::EaseOutCubic);
        camera.slide = Some((anim, seen - camera.origin()));
        Some(camera.origin() - before)
    }

    pub fn are_animations_ongoing(&self) -> bool {
        self.camera.as_ref().is_some_and(|c| {
            !c.level.is_done() || c.slide.as_ref().is_some_and(|(anim, _)| !anim.is_done())
        })
    }

    pub fn advance_animations(&mut self) {
        if let Some(camera) = &mut self.camera {
            camera.slide.take_if(|(anim, _)| anim.is_done());
            if camera.level.is_done() && camera.level.to() == 1. {
                self.camera = None;
            }
        }
    }

    pub fn apply<R: NiriRenderer>(
        &self,
        output: &Output,
        elements: Vec<OutputRenderElements<R>>,
    ) -> Vec<ZoomRenderElement<R>> {
        let Some(camera) = self.camera.as_ref().filter(|c| c.output == *output) else {
            return elements.into_iter().map(Into::into).collect();
        };

        let level = camera.level.value();
        let scale = output.current_scale().fractional_scale();
        let offset = (Point::default() - camera.seen_origin())
            .upscale(level)
            .to_physical_precise_round(scale);
        elements
            .into_iter()
            .map(|elem| {
                let elem = RescaleRenderElement::from_element(elem, Point::from((0, 0)), level);
                RelocateRenderElement::from_element(elem, offset, Relocate::Relative).into()
            })
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use smithay::output::{PhysicalProperties, Subpixel};

    use super::*;

    fn output() -> Output {
        let props = PhysicalProperties {
            size: (0, 0).into(),
            subpixel: Subpixel::Unknown,
            make: String::new(),
            model: String::new(),
            serial_number: String::new(),
        };
        Output::new(String::from("test"), props)
    }

    fn at(clock: &mut Clock, ms: u64) {
        clock.set_unadjusted(Duration::from_millis(ms));
    }

    #[test]
    fn stays_inside_the_desktop_and_under_the_pointer() {
        let mut clock = Clock::with_time(Duration::ZERO);
        let output = output();
        let size = Size::from((1920., 1080.));
        let ws = WorkspaceId::specific(1);
        let mut zoom = DesktopZoom::default();
        let by = |zoom: &mut DesktopZoom, clock: &Clock, pos: (f64, f64), factor| {
            zoom.zoom_by(clock, &output, size, ws, None, pos.into(), factor)
        };

        by(&mut zoom, &clock, (100., 100.), 0.5);
        assert!(zoom.output().is_none());

        // Halfway through, the pointer still sees what it was pointing at.
        by(&mut zoom, &clock, (400., 300.), 2.);
        for ms in [0, 60, 120, 1000] {
            at(&mut clock, ms);
            let pos = zoom.from_screen(&output, (400., 300.).into());
            assert!((pos.x - 400.).abs() < 0.001 && (pos.y - 300.).abs() < 0.001);
        }

        zoom.follow((1919., 1079.).into());
        let corner = zoom.from_screen(&output, (1920., 1080.).into());
        assert!((corner.x - 1919.).abs() < 0.001 && (corner.y - 1079.).abs() < 0.001);

        assert!(zoom.press(1));
        zoom.drag((5000., 5000.).into());
        assert_eq!(zoom.from_screen(&output, (0., 0.).into()), (0., 0.).into());
        // The edge doesn't store the extra way.
        zoom.drag((-10., 0.).into());
        assert_eq!(zoom.from_screen(&output, (0., 0.).into()), (10., 0.).into());
        assert!(!zoom.release(2));
        assert!(zoom.release(1));

        // A click without moving doesn't change how close it is.
        assert!(zoom.press(1) && zoom.release(1));
        assert_eq!(zoom.level_on(Some(&output)), 2.);
        zoom.leave(&clock);
        assert!(!zoom.press(1));
        at(&mut clock, 2000);
        zoom.advance_animations();
        assert!(zoom.output().is_none());

        // And holding it from afar doesn't get closer.
        assert!(!zoom.press(1) && !zoom.is_dragging());
        zoom.drag((10., 10.).into());
        assert_eq!(zoom.level_on(Some(&output)), 1.);
    }

    #[test]
    fn goes_to_a_window_and_back() {
        let mut clock = Clock::with_time(Duration::ZERO);
        let output = output();
        let size = Size::from((1920., 1080.));
        let ws = WorkspaceId::specific(1);
        let (small, other) = (MappedId::next(), MappedId::next());
        let rect = Rectangle::new(Point::new(1440., 810.), Size::new(240., 135.));
        let mut zoom = DesktopZoom::default();
        let toggle = |zoom: &mut DesktopZoom, clock: &Clock, id, rect| {
            zoom.toggle_window(clock, &output, size, ws, id, rect)
        };

        // The one that already fills the screen stays as it is.
        assert!(!toggle(&mut zoom, &clock, small, Rectangle::from_size(size)));
        assert!(zoom.output().is_none());

        assert!(toggle(&mut zoom, &clock, small, rect));
        assert!(zoom.is_close_to(small));
        // The view never leaves the desktop on the way there, nor the window.
        for ms in [0, 50, 100, 150, 1000] {
            at(&mut clock, ms);
            let start = zoom.from_screen(&output, (0., 0.).into());
            let end = zoom.from_screen(&output, (1920., 1080.).into());
            let view = Rectangle::new(start, (end - start).to_size());
            assert!(view.contains_rect(rect), "{view:?}");
            assert!(start.x > -0.01 && end.x < 1920.01 && end.y < 1080.01);
        }
        let center = zoom.from_screen(&output, (960., 540.).into());
        assert!((center.x - 1560.).abs() < 0.01 && (center.y - 877.5).abs() < 0.01);
        assert!((zoom.level() - 8. * WINDOW_FILL).abs() < 0.01);

        // From one to another, and back.
        let next = Rectangle::new(Point::new(0., 0.), Size::new(480., 270.));
        assert!(toggle(&mut zoom, &clock, other, next));
        at(&mut clock, 2000);
        assert!(zoom.is_close_to(other) && !zoom.is_close_to(small));
        assert!(!toggle(&mut zoom, &clock, other, next));
        at(&mut clock, 3000);
        zoom.advance_animations();
        assert!(zoom.output().is_none());
    }
}
