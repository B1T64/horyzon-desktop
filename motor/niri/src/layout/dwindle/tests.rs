// SPDX-License-Identifier: GPL-3.0-only
use proptest::prelude::*;
use smithay::utils::Point;

use super::*;

fn area() -> Rectangle<f64, Logical> {
    Rectangle::from_size(Size::new(1600., 900.))
}

fn tree(ids: &[u32]) -> Tree<u32> {
    let mut tree = Tree::default();
    for n in 1..=ids.len() {
        tree.sync(&ids[..n], false, area(), 0.);
    }
    tree
}

fn rects(tree: &Tree<u32>) -> Vec<(f64, f64, f64, f64)> {
    let places = tree.places(area(), 0.);
    places.iter().map(|r| (r.loc.x, r.loc.y, r.size.w, r.size.h)).collect()
}

#[test]
fn each_new_window_takes_half_of_the_last_one() {
    assert_eq!(
        rects(&tree(&[1, 2, 3, 4, 5])),
        [
            (0., 0., 800., 900.),
            (800., 0., 800., 450.),
            (800., 450., 400., 450.),
            (1200., 450., 400., 225.),
            (1200., 675., 400., 225.),
        ]
    );
}

#[test]
fn closing_one_gives_its_space_back() {
    let mut tree = tree(&[1, 2, 3]);
    tree.sync(&[1, 3], false, area(), 0.);
    assert_eq!(rects(&tree), [(0., 0., 800., 900.), (800., 0., 800., 900.)]);
    tree.sync(&[3], false, area(), 0.);
    assert_eq!(rects(&tree), [(0., 0., 1600., 900.)]);
    tree.sync(&[], false, area(), 0.);
    assert!(rects(&tree).is_empty());
}

#[test]
fn grid_gives_the_same_to_all() {
    let mut tree = Tree::default();
    tree.sync(&[1], true, area(), 0.);
    assert_eq!(rects(&tree), [(0., 0., 1600., 900.)]);
    tree.sync(&[1, 2, 3], true, area(), 0.);
    let three = [(0., 0., 800., 900.), (800., 0., 800., 450.), (800., 450., 800., 450.)];
    assert_eq!(rects(&tree), three);
    assert_eq!(tree.place_after(area(), 0., 2).loc, Point::new(800., 450.));

    // An edge stays where it was left until there are more or fewer of them.
    assert!(tree.drag(area(), 0., 0, Side::Right, 160.));
    tree.sync(&[3, 2, 1], true, area(), 0.);
    assert_eq!(rects(&tree)[0], (0., 0., 960., 900.));
    tree.even();
    tree.sync(&[3, 2, 1], true, area(), 0.);
    assert_eq!(rects(&tree), three);

    // Closing one and going to the other layout and back.
    tree.sync(&[1, 2], true, area(), 0.);
    assert_eq!(rects(&tree), [(0., 0., 800., 900.), (800., 0., 800., 900.)]);
    tree.sync(&[1, 2, 3, 4], false, area(), 0.);
    assert_eq!(rects(&tree)[3], (1200., 450., 400., 450.));
    tree.sync(&[1, 2, 3, 4], true, area(), 0.);
    assert_eq!(rects(&tree)[3], (800., 450., 800., 450.));

    // With gaps, and on a screen that is taller than wide.
    for (w, h) in [(1896., 1010.), (1010., 1896.)] {
        let area = Rectangle::new(Point::new(12., 58.), Size::new(w, h));
        tree.sync(&[1, 2, 3, 4, 5, 6, 7, 8, 9], true, area, 12.);
        for place in tree.places(area, 12.) {
            assert!((place.size.w - (w - 24.) / 3.).abs() < 0.01, "{place:?}");
            assert!((place.size.h - (h - 24.) / 3.).abs() < 0.01, "{place:?}");
        }
    }
}

#[test]
fn swapping_keeps_the_places() {
    let mut tree = tree(&[1, 2, 3]);
    let before = rects(&tree);
    tree.sync(&[3, 2, 1], false, area(), 0.);
    assert_eq!(rects(&tree), before);
    assert_eq!(tree.ids(), [3, 2, 1]);
}

#[test]
fn edges_and_neighbors() {
    let mut tree = tree(&[1, 2, 3]);
    assert!(!tree.drag(area(), 0., 0, Side::Left, 100.));
    assert!(tree.drag(area(), 0., 2, Side::Left, -160.));
    assert!(tree.drag(area(), 0., 1, Side::Down, 90.));
    assert_eq!(
        rects(&tree),
        [(0., 0., 640., 900.), (640., 0., 960., 540.), (640., 540., 960., 360.)]
    );

    let places: Vec<_> = tree.places(area(), 0.).into_iter().map(Some).collect();
    assert_eq!(neighbor(&places, 0, Side::Right), Some(1));
    assert_eq!(neighbor(&places, 2, Side::Left), Some(0));
    assert_eq!(neighbor(&places, 2, Side::Up), Some(1));
    assert_eq!(neighbor(&places, 2, Side::Down), None);
    tree.even();
    assert_eq!(rects(&tree)[0], (0., 0., 800., 900.));
}

proptest! {
    #[test]
    fn places_never_overlap(is_grid: bool, ids in proptest::collection::vec(0u32..40, 1..25), gap in 0f64..20.) {
        let mut tree = Tree::default();
        let mut open = Vec::new();
        for id in ids {
            // Opening one that is already open closes it.
            match open.iter().position(|x| *x == id) {
                Some(idx) => { open.remove(idx); }
                None => open.insert(id as usize % (open.len() + 1), id),
            }
            tree.sync(&open, is_grid, area(), gap);
            prop_assert_eq!(&tree.ids(), &open);

            let places = tree.places(area(), gap);
            prop_assert_eq!(places.len(), open.len());
            for (i, a) in places.iter().enumerate() {
                prop_assert!(a.size.w >= 1. && a.size.h >= 1.);
                // So deep that there is nothing left to share.
                if a.size.w < 30. || a.size.h < 30. {
                    continue;
                }
                prop_assert!(area().contains_rect(*a));
                prop_assert!(places[..i].iter().all(|b| !a.overlaps(*b)));
            }
        }
    }
}
