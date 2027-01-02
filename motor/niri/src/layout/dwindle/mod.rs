// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: windows that share the whole screen, however many there are. Either in a grid of even
//! places, or in the dwindle layout of Hyprland, where every new one takes half of another one.
//!
//! How the space is split is decided by Horyzon's C++ code, in `nucleo/src/reparto`. There, windows
//! are only numbers; [`Tree`] remembers which window is each one. [`Slot`] is the place a window
//! got: it keeps a readable size and is drawn smaller when the place is too small, so that getting
//! closer to it shows all of its contents.

use std::ptr::{self, NonNull};

use smithay::utils::{Logical, Point, Rectangle, Size};

pub use self::slot::Slot;

mod slot;

/// The same numbers as `Lado` in `arbol.hpp`.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Side {
    Left,
    Right,
    Up,
    Down,
}

/// `Lugar` in `arbol.hpp`.
#[repr(C)]
#[derive(Debug, Clone, Copy, Default)]
struct Place {
    x: f64,
    y: f64,
    w: f64,
    h: f64,
}

/// `Arbol` in `arbol.hpp`.
#[repr(C)]
struct Raw {
    _private: [u8; 0],
}

// `nucleo/src/reparto/puente.cpp`, compiled by `build.rs`.
unsafe extern "C" {
    fn horyzon_arbol_copia(from: *const Raw) -> *mut Raw;
    fn horyzon_arbol_borrar(tree: *mut Raw);
    fn horyzon_arbol_poner(
        tree: *mut Raw,
        were: *const i32,
        len: usize,
        is_grid: bool,
        area: *const Place,
        gap: f64,
    );
    fn horyzon_arbol_lugares(
        tree: *const Raw,
        one_more: bool,
        area: *const Place,
        gap: f64,
        out: *mut Place,
        room: usize,
    ) -> usize;
    fn horyzon_arbol_despues(tree: *const Raw, idx: i32, area: *const Place, gap: f64) -> Place;
    fn horyzon_arbol_arrastrar(
        tree: *mut Raw,
        idx: i32,
        side: Side,
        by: f64,
        area: *const Place,
        gap: f64,
    ) -> bool;
    fn horyzon_arbol_emparejar(tree: *mut Raw);
    fn horyzon_vecino(places: *const Place, len: usize, from: i32, side: Side) -> i32;
}

impl From<Rectangle<f64, Logical>> for Place {
    fn from(r: Rectangle<f64, Logical>) -> Self {
        Self {
            x: r.loc.x,
            y: r.loc.y,
            w: r.size.w,
            h: r.size.h,
        }
    }
}

impl From<Place> for Rectangle<f64, Logical> {
    fn from(p: Place) -> Self {
        Self::new(Point::from((p.x, p.y)), Size::from((p.w, p.h)))
    }
}

#[derive(Debug)]
pub struct Tree<I> {
    /// Never null, and only this `Tree` has it.
    raw: NonNull<Raw>,
    ids: Vec<I>,
}

impl<I> Default for Tree<I> {
    fn default() -> Self {
        Self {
            raw: copy(ptr::null()),
            ids: Vec::new(),
        }
    }
}

impl<I: Clone> Clone for Tree<I> {
    fn clone(&self) -> Self {
        Self {
            raw: copy(self.raw.as_ptr()),
            ids: self.ids.clone(),
        }
    }
}

impl<I> Drop for Tree<I> {
    fn drop(&mut self) {
        // SAFETY: it came from `copy` and nobody else has it.
        unsafe { horyzon_arbol_borrar(self.raw.as_ptr()) }
    }
}

/// A copy, or an empty one out of a null pointer.
fn copy(from: *const Raw) -> NonNull<Raw> {
    // SAFETY: `from` is null or alive, and the other side never returns null.
    NonNull::new(unsafe { horyzon_arbol_copia(from) }).unwrap()
}

impl<I: Clone + PartialEq> Tree<I> {
    /// Makes the leaves be `ids`, in that order. A new one splits the one before it, or makes all
    /// of them give it some space.
    pub fn sync(&mut self, ids: &[I], is_grid: bool, area: Rectangle<f64, Logical>, gap: f64) {
        let were = ids.iter().map(|id| self.ids.iter().position(|old| old == id));
        let were: Vec<i32> = were.map(|idx| idx.map_or(-1, |idx| idx as i32)).collect();
        // SAFETY: the pointers are alive for the call, and `len` is the one of `were`.
        unsafe {
            let (raw, len) = (self.raw.as_ptr(), were.len());
            horyzon_arbol_poner(raw, were.as_ptr(), len, is_grid, &area.into(), gap);
        }
        self.ids = ids.to_vec();
    }

    pub fn ids(&self) -> Vec<I> {
        self.ids.clone()
    }

    /// The place of every leaf, in order.
    pub fn places(&self, area: Rectangle<f64, Logical>, gap: f64) -> Vec<Rectangle<f64, Logical>> {
        self.fetch(false, area, gap)
    }

    /// The places of a grid if there was another window in it.
    pub fn grid_with_one_more(
        &self,
        area: Rectangle<f64, Logical>,
        gap: f64,
    ) -> Option<Vec<Rectangle<f64, Logical>>> {
        Some(self.fetch(true, area, gap)).filter(|places| !places.is_empty())
    }

    fn fetch(
        &self,
        one_more: bool,
        area: Rectangle<f64, Logical>,
        gap: f64,
    ) -> Vec<Rectangle<f64, Logical>> {
        let mut out = vec![Place::default(); self.ids.len() + 1];
        // SAFETY: it writes up to `out.len()` places.
        let count = unsafe {
            let (raw, room) = (self.raw.as_ptr(), out.len());
            horyzon_arbol_lugares(raw, one_more, &area.into(), gap, out.as_mut_ptr(), room)
        };
        out.truncate(count);
        out.into_iter().map(Rectangle::from).collect()
    }

    /// Where a new window would go if it was opened after leaf `idx`.
    pub fn place_after(
        &self,
        area: Rectangle<f64, Logical>,
        gap: f64,
        idx: usize,
    ) -> Rectangle<f64, Logical> {
        // SAFETY: the pointers are alive for the call; the other side checks `idx`.
        unsafe { horyzon_arbol_despues(self.raw.as_ptr(), idx as i32, &area.into(), gap) }.into()
    }

    /// Moves the edge that leaf `idx` has on a `side`, if it is not the one of the screen.
    pub fn drag(
        &mut self,
        area: Rectangle<f64, Logical>,
        gap: f64,
        idx: usize,
        side: Side,
        by: f64,
    ) -> bool {
        let raw = self.raw.as_ptr();
        // SAFETY: the pointers are alive for the call.
        unsafe { horyzon_arbol_arrastrar(raw, idx as i32, side, by, &area.into(), gap) }
    }

    /// Back to halves, or to all of them being the same.
    pub fn even(&mut self) {
        // SAFETY: it is alive.
        unsafe { horyzon_arbol_emparejar(self.raw.as_ptr()) }
    }
}

/// The closest place on a side, out of those that share some of that edge.
pub fn neighbor(
    places: &[Option<Rectangle<f64, Logical>>],
    from: usize,
    side: Side,
) -> Option<usize> {
    // One without a place has no width.
    let places = places.iter().map(|place| place.map_or(Place::default(), Place::from));
    let places: Vec<_> = places.collect();
    // SAFETY: `len` is the one of `places`.
    let idx = unsafe { horyzon_vecino(places.as_ptr(), places.len(), from as i32, side) };
    usize::try_from(idx).ok()
}

#[cfg(test)]
mod tests;
