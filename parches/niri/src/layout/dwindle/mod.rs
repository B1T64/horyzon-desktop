//! Horyzon: windows that share the whole screen, however many there are. Either in a grid of even
//! places, or in the dwindle layout of Hyprland, where every new one takes half of another one.
//!
//! [`Tree`] splits the space and knows nothing about windows other than their ids. [`Slot`] is the
//! place a window got: it keeps a readable size and is drawn smaller when the place is too small,
//! so that getting closer to it shows all of its contents.

use smithay::utils::{Logical, Rectangle, Size};

pub use self::slot::Slot;

mod slot;

/// Each half of a split keeps at least this part of it.
const MIN_RATIO: f64 = 0.05;

/// How much longer the other side must be to split a space the other way.
const TURN: f64 = 1.3;

/// Edges closer than this are at the same distance, in logical pixels.
const EDGE_TOLERANCE: f64 = 0.5;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Side {
    Left,
    Right,
    Up,
    Down,
}

#[derive(Debug, Clone, PartialEq)]
enum Node<I> {
    Leaf(I),
    Split {
        /// Side by side, or one above the other. Decided when the space is given out.
        wide: Option<bool>,
        ratio: f64,
        halves: Box<[Node<I>; 2]>,
    },
}

#[derive(Debug, Clone, PartialEq)]
pub struct Tree<I> {
    root: Option<Node<I>>,
    /// Even places instead of halves of halves.
    is_grid: bool,
    /// The space that was given out the last time.
    area: Size<f64, Logical>,
}

fn is_wide(area: Rectangle<f64, Logical>) -> bool {
    area.size.w > area.size.h
}

/// Length of the space along which it gets split, without the gap.
fn length(area: Rectangle<f64, Logical>, wide: bool, gap: f64) -> f64 {
    let len = if wide { area.size.w } else { area.size.h };
    f64::max(2., len - gap)
}

fn split(
    area: Rectangle<f64, Logical>,
    wide: bool,
    ratio: f64,
    gap: f64,
) -> [Rectangle<f64, Logical>; 2] {
    let len = length(area, wide, gap);
    let first = (len * ratio).clamp(1., len - 1.);
    let (mut a, mut b) = (area, area);
    if wide {
        a.size.w = first;
        b.size.w = len - first;
        b.loc.x = f64::max(area.loc.x, area.loc.x + area.size.w - b.size.w);
    } else {
        a.size.h = first;
        b.size.h = len - first;
        b.loc.y = f64::max(area.loc.y, area.loc.y + area.size.h - b.size.h);
    }
    [a, b]
}

impl<I> Node<I> {
    /// Places of the same length, one after the other.
    fn line(nodes: Vec<Self>, wide: bool, mut len: f64, gap: f64) -> Self {
        let each = f64::max(1., (len - gap * (nodes.len() - 1) as f64) / nodes.len() as f64);
        let mut ratios = Vec::new();
        for _ in 1..nodes.len() {
            ratios.push((each / f64::max(2., len - gap)).clamp(0., 1.));
            len -= each + gap;
        }
        let mut nodes = nodes.into_iter().rev();
        let last = nodes.next().unwrap();
        nodes.zip(ratios.into_iter().rev()).fold(last, |rest, (node, ratio)| Self::Split {
            wide: Some(wide),
            ratio,
            halves: Box::new([node, rest]),
        })
    }

    /// As many lines as windows in each, or almost; the first lines have fewer and bigger ones.
    fn grid(ids: impl ExactSizeIterator<Item = I>, size: Size<f64, Logical>, gap: f64) -> Self {
        let count = ids.len();
        let lines = (count as f64).sqrt().ceil() as usize;
        let wide = size.w > size.h;
        let (along, across) = if wide { (size.w, size.h) } else { (size.h, size.w) };

        let mut ids = ids.map(Self::Leaf);
        let lines = (0..lines)
            .map(|line| {
                let more = line >= lines - count % lines;
                let line = ids.by_ref().take(count / lines + usize::from(more)).collect();
                Self::line(line, !wide, across, gap)
            })
            .collect();
        Self::line(lines, wide, along, gap)
    }
}

impl<I: Clone + PartialEq> Node<I> {
    fn leaves(&self) -> usize {
        match self {
            Self::Leaf(_) => 1,
            Self::Split { halves, .. } => halves.iter().map(Self::leaves).sum(),
        }
    }

    fn for_each(&mut self, f: &mut impl FnMut(&mut I)) {
        match self {
            Self::Leaf(id) => f(id),
            Self::Split { halves, .. } => halves.iter_mut().for_each(|half| half.for_each(f)),
        }
    }

    /// Drops the leaves that are gone; the other half of their split takes all of its space.
    fn retain(self, keep: &impl Fn(&I) -> bool) -> Option<Self> {
        match self {
            Self::Leaf(id) => keep(&id).then_some(Self::Leaf(id)),
            Self::Split {
                wide,
                ratio,
                halves,
            } => {
                let [a, b] = *halves;
                match (a.retain(keep), b.retain(keep)) {
                    (Some(a), Some(b)) => Some(Self::Split {
                        wide,
                        ratio,
                        halves: Box::new([a, b]),
                    }),
                    (a, b) => a.or(b),
                }
            }
        }
    }

    /// Splits the leaf `at` in two, with the new one after it, or before it.
    fn insert(&mut self, at: &I, new: &I, before: bool) -> bool {
        match self {
            Self::Leaf(id) if id == at => {
                let mut halves = [Self::Leaf(id.clone()), Self::Leaf(new.clone())];
                if before {
                    halves.reverse();
                }
                *self = Self::Split {
                    wide: None,
                    ratio: 0.5,
                    halves: Box::new(halves),
                };
                true
            }
            Self::Leaf(_) => false,
            Self::Split { halves, .. } => halves.iter_mut().any(|half| half.insert(at, new, before)),
        }
    }

    /// Chooses how to split each space. One that was already split only turns when its proportions
    /// are clearly other ones, so that resizing a bit doesn't rearrange the windows later.
    fn orient(&mut self, area: Rectangle<f64, Logical>, gap: f64) {
        if let Self::Split {
            wide,
            ratio,
            halves,
        } = self
        {
            let (w, h) = (area.size.w, area.size.h);
            let wide = wide.insert(match *wide {
                Some(true) => h <= w * TURN,
                Some(false) => w > h * TURN,
                None => is_wide(area),
            });
            for (half, area) in halves.iter_mut().zip(split(area, *wide, *ratio, gap)) {
                half.orient(area, gap);
            }
        }
    }

    fn places(
        &self,
        area: Rectangle<f64, Logical>,
        gap: f64,
        out: &mut Vec<Rectangle<f64, Logical>>,
    ) {
        match self {
            Self::Leaf(_) => out.push(area),
            Self::Split {
                wide,
                ratio,
                halves,
            } => {
                let wide = wide.unwrap_or_else(|| is_wide(area));
                for (half, area) in halves.iter().zip(split(area, wide, *ratio, gap)) {
                    half.places(area, gap, out);
                }
            }
        }
    }

    fn drag(
        &mut self,
        area: Rectangle<f64, Logical>,
        gap: f64,
        idx: usize,
        side: Side,
        by: f64,
    ) -> bool {
        let Self::Split {
            wide,
            ratio,
            halves,
        } = self
        else {
            return false;
        };

        let wide = wide.unwrap_or_else(|| is_wide(area));
        let areas = split(area, wide, *ratio, gap);
        let first = halves[0].leaves();
        let half = usize::from(idx >= first);
        if halves[half].drag(areas[half], gap, idx - half * first, side, by) {
            return true;
        }

        let sides = if wide {
            [Side::Right, Side::Left]
        } else {
            [Side::Down, Side::Up]
        };
        if side != sides[half] {
            return false;
        }
        *ratio = (*ratio + by / length(area, wide, gap)).clamp(MIN_RATIO, 1. - MIN_RATIO);
        true
    }

    fn even(&mut self) {
        if let Self::Split { ratio, halves, .. } = self {
            *ratio = 0.5;
            halves.iter_mut().for_each(Self::even);
        }
    }
}

impl<I> Default for Tree<I> {
    fn default() -> Self {
        Self {
            root: None,
            is_grid: false,
            area: Size::default(),
        }
    }
}

impl<I: Clone + PartialEq> Tree<I> {
    /// Makes the leaves be `ids`, in that order. A new one splits the one before it, or makes all
    /// of them give it some space.
    pub fn sync(&mut self, ids: &[I], is_grid: bool, area: Rectangle<f64, Logical>, gap: f64) {
        if self.is_grid != is_grid {
            *self = Self {
                is_grid,
                ..Self::default()
            };
        }

        let before = self.ids();
        let same = before.len() == ids.len() && before.iter().all(|id| ids.contains(id));
        let same = same && self.area == area.size;
        self.area = area.size;
        if is_grid && !same {
            let ids = ids.iter().cloned();
            self.root = (ids.len() > 0).then(|| Node::grid(ids, area.size, gap));
            return;
        }

        self.root = self.root.take().and_then(|root| root.retain(&|id| ids.contains(id)));

        for (idx, id) in ids.iter().enumerate() {
            let Some(root) = &mut self.root else {
                self.root = Some(Node::Leaf(id.clone()));
                continue;
            };
            let mut known = false;
            root.for_each(&mut |leaf| known |= leaf == id);
            if known {
                continue;
            }
            if idx > 0 {
                root.insert(&ids[idx - 1], id, false);
            } else {
                let mut first = None;
                root.for_each(&mut |leaf| {
                    first.get_or_insert_with(|| leaf.clone());
                });
                root.insert(&first.unwrap(), id, true);
            }
        }

        // Windows that were only moved around keep the places and swap who is in them.
        if let Some(root) = &mut self.root {
            let mut ids = ids.iter();
            root.for_each(&mut |leaf| leaf.clone_from(ids.next().unwrap()));
        }

        if let Some(root) = self.root.as_mut().filter(|_| !is_grid && !same) {
            root.orient(area, gap);
        }
    }

    pub fn ids(&self) -> Vec<I> {
        let mut ids = Vec::new();
        if let Some(root) = &mut self.root.clone() {
            root.for_each(&mut |leaf| ids.push(leaf.clone()));
        }
        ids
    }

    /// The place of every leaf, in order.
    pub fn places(&self, area: Rectangle<f64, Logical>, gap: f64) -> Vec<Rectangle<f64, Logical>> {
        let mut out = Vec::new();
        if let Some(root) = &self.root {
            root.places(area, gap, &mut out);
        }
        out
    }

    /// The places of a grid if there was another window in it.
    pub fn grid_with_one_more(
        &self,
        area: Rectangle<f64, Logical>,
        gap: f64,
    ) -> Option<Vec<Rectangle<f64, Logical>>> {
        self.is_grid.then(|| {
            let mut places = Vec::new();
            Node::grid(0..self.ids().len() + 1, area.size, gap).places(area, gap, &mut places);
            places
        })
    }

    /// Where a new window would go if it was opened after leaf `idx`.
    pub fn place_after(
        &self,
        area: Rectangle<f64, Logical>,
        gap: f64,
        idx: usize,
    ) -> Rectangle<f64, Logical> {
        if let Some(places) = self.grid_with_one_more(area, gap) {
            return places.get(idx + 1).copied().unwrap_or(area);
        }
        let places = self.places(area, gap);
        places.get(idx).map_or(area, |place| {
            split(*place, is_wide(*place), 0.5, gap)[1]
        })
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
        let root = self.root.as_mut();
        root.is_some_and(|root| root.drag(area, gap, idx, side, by))
    }

    /// Back to halves, or to all of them being the same.
    pub fn even(&mut self) {
        if self.is_grid {
            self.area = Size::default();
            return;
        }
        if let Some(root) = &mut self.root {
            root.even();
        }
    }
}

/// The closest place on a side, out of those that share some of that edge.
pub fn neighbor(
    places: &[Option<Rectangle<f64, Logical>>],
    from: usize,
    side: Side,
) -> Option<usize> {
    // Turned so that the side is always to the right.
    let turn = |r: Rectangle<f64, Logical>| {
        let (x, y) = ((r.loc.x, r.loc.x + r.size.w), (r.loc.y, r.loc.y + r.size.h));
        match side {
            Side::Right => (x, y),
            Side::Left => ((-x.1, -x.0), y),
            Side::Down => (y, x),
            Side::Up => ((-y.1, -y.0), x),
        }
    };
    let (along, across) = turn(places[from]?);

    let mut best: Option<(usize, f64, f64)> = None;
    for (idx, place) in places.iter().enumerate() {
        let Some((a, c)) = place.map(turn) else {
            continue;
        };
        let distance = a.0 - along.1;
        let shared = f64::min(c.1, across.1) - f64::max(c.0, across.0);
        if idx == from || distance < -EDGE_TOLERANCE || shared <= 0. {
            continue;
        }
        let closer = |(_, d, s): (usize, f64, f64)| {
            distance < d - EDGE_TOLERANCE
                || (distance < d + EDGE_TOLERANCE && shared > s)
        };
        if best.is_none_or(closer) {
            best = Some((idx, distance, shared));
        }
    }
    best.map(|(idx, _, _)| idx)
}

#[cfg(test)]
mod tests;
