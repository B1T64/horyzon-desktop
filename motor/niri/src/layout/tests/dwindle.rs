// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: windows that share the space, like in Hyprland or in a grid.

use super::*;

fn options() -> Options {
    options_for(ColumnDisplay::Dwindle)
}

fn options_for(display: ColumnDisplay) -> Options {
    Options {
        layout: niri_config::Layout {
            default_column_display: display,
            gaps: 0.,
            ..Default::default()
        },
        ..Default::default()
    }
}

fn open(id: usize) -> Op {
    Op::AddWindow {
        params: TestWindowParams::new(id),
    }
}

fn settle(layout: &mut Layout<TestWindow>) {
    let ids: Vec<_> = layout.windows().map(|(_, win)| *win.id()).collect();
    check_ops_on_layout(layout, ids.into_iter().map(Op::Communicate));
    check_ops_on_layout(layout, [Op::CompleteAnimations]);
}

/// Where each window is seen: id, x, y, width and height.
fn seen(layout: &Layout<TestWindow>) -> Vec<(usize, i32, i32, i32, i32)> {
    let workspace = layout.active_workspace().unwrap();
    let mut rv: Vec<_> = workspace
        .tiles_with_render_positions()
        .map(|(tile, pos, _)| {
            let rect = tile.visual_window_rect();
            let (loc, size) = (pos + rect.loc, rect.size);
            let px = |x: f64| x.round() as i32;
            (*tile.window().id(), px(loc.x), px(loc.y), px(size.w), px(size.h))
        })
        .collect();
    rv.sort();
    rv
}

fn three() -> Layout<TestWindow> {
    let mut layout = check_ops_with_options(options(), [Op::AddOutput(1)]);
    for id in 1..=3 {
        check_ops_on_layout(&mut layout, [open(id)]);
        settle(&mut layout);
    }
    layout
}

// The output is 1280×720.
const THREE: [(usize, i32, i32, i32, i32); 3] = [
    (1, 0, 0, 640, 720),
    (2, 640, 0, 640, 360),
    (3, 640, 360, 640, 360),
];

#[test]
fn each_window_takes_half_of_the_focused_one() {
    let mut layout = three();
    assert_eq!(seen(&layout), THREE);

    // It is focused and going back focuses the one that it took its space from.
    assert_eq!(layout.focus().unwrap().id(), &3);
    check_ops_on_layout(&mut layout, [Op::CloseWindow(3)]);
    settle(&mut layout);
    assert_eq!(layout.focus().unwrap().id(), &2);
    assert_eq!(seen(&layout), [(1, 0, 0, 640, 720), (2, 640, 0, 640, 720)]);
}

#[test]
fn small_windows_are_drawn_smaller() {
    let mut layout = three();
    check_ops_on_layout(&mut layout, [open(4), open(5), open(6)]);
    settle(&mut layout);

    let workspace = layout.active_workspace().unwrap();
    for (tile, _, _) in workspace.tiles_with_render_positions() {
        let size = tile.window_size();
        assert!(size.w >= 600. && size.h >= 320., "{size:?}");
    }
    assert_eq!(
        seen(&layout)[3..],
        [(4, 960, 360, 320, 180), (5, 960, 540, 160, 180), (6, 1120, 540, 160, 180)]
    );

    // A click lands on what is seen there.
    for (pos, id) in [((970., 530.), 4), ((1110., 550.), 5), ((1130., 710.), 6)] {
        let (win, _) = workspace.window_under(Point::from(pos)).unwrap();
        assert_eq!(win.id(), &id);
    }
}

#[test]
fn arrows_go_to_what_is_next_to_it() {
    let mut layout = three();
    for (op, id) in [
        (Op::FocusColumnLeft, 1),
        (Op::FocusColumnRight, 2),
        (Op::FocusWindowDown, 3),
        (Op::FocusWindowUp, 2),
        (Op::FocusColumnRight, 2),
    ] {
        check_ops_on_layout(&mut layout, [op]);
        assert_eq!(layout.focus().unwrap().id(), &id);
    }

    check_ops_on_layout(&mut layout, [Op::MoveColumnLeft { focus: true }]);
    settle(&mut layout);
    assert_eq!(layout.focus().unwrap().id(), &2);
    assert_eq!(
        seen(&layout),
        [(1, 640, 0, 640, 360), (2, 0, 0, 640, 720), (3, 640, 360, 640, 360)]
    );
}

#[test]
fn fullscreen_and_maximized_come_back_to_the_same_place() {
    let mut layout = three();
    for (on, off) in [
        (Op::FullscreenWindow(1), Op::FullscreenWindow(1)),
        (
            Op::MaximizeWindowToEdges { id: Some(2) },
            Op::MaximizeWindowToEdges { id: Some(2) },
        ),
        (Op::MaximizeColumn, Op::MaximizeColumn),
    ] {
        check_ops_on_layout(&mut layout, [on]);
        settle(&mut layout);
        assert!(seen(&layout).iter().any(|win| (win.3, win.4) == (1280, 720)));
        check_ops_on_layout(&mut layout, [off]);
        settle(&mut layout);
        assert_eq!(seen(&layout), THREE);
    }
}

#[test]
fn resizing_moves_the_edge_between_them() {
    let mut layout = three();
    check_ops_on_layout(
        &mut layout,
        [Op::SetColumnWidth(SizeChange::AdjustProportion(10.))],
    );
    settle(&mut layout);
    assert_eq!(
        seen(&layout),
        // The first one is drawn a bit smaller, and its size gets rounded before that.
        [(1, 0, 0, 512, 719), (2, 512, 0, 768, 360), (3, 512, 360, 768, 360)]
    );
}

#[test]
fn in_a_grid_a_window_that_cant_be_small_fits_too() {
    let mut layout = check_ops_with_options(options_for(ColumnDisplay::Grid), [Op::AddOutput(1)]);
    for id in 1..=4 {
        let mut params = TestWindowParams::new(id);
        if id == 2 {
            // Modrinth App asks for about this much of a screen.
            params.min_max_size = (Size::from((800, 600)), Size::from((0, 0)));
        }
        check_ops_on_layout(&mut layout, [Op::AddWindow { params }]);
        settle(&mut layout);
    }
    assert_eq!(layout.focus().unwrap().id(), &4);

    let places = [
        (1, 0, 0, 640, 360),
        (2, 0, 360, 640, 360),
        (3, 640, 0, 640, 360),
        (4, 640, 360, 640, 360),
    ];
    assert_eq!(seen(&layout), places);

    // It got at least the size that it needs, and the others didn't move.
    let workspace = layout.active_workspace().unwrap();
    for (tile, _, _) in workspace.tiles_with_render_positions() {
        let size = tile.window_size();
        let is_big = size.w > 799. && size.h > 599.;
        assert_eq!(is_big, *tile.window().id() == 2, "{size:?}");
    }

    check_ops_on_layout(&mut layout, [Op::CloseWindow(1)]);
    settle(&mut layout);
    assert_eq!(
        seen(&layout),
        [(2, 0, 0, 640, 720), (3, 640, 0, 640, 360), (4, 640, 360, 640, 360)]
    );
}

#[test]
fn in_a_grid_a_window_goes_where_it_is_dropped() {
    let mut layout = check_ops_with_options(options_for(ColumnDisplay::Grid), [Op::AddOutput(1)]);
    check_ops_on_layout(&mut layout, [open(1), open(2)]);
    settle(&mut layout);
    let on_the_left = |layout: &Layout<TestWindow>| {
        seen(layout).into_iter().find(|win| win.1 == 0).unwrap().0
    };
    for (from, to, left) in [(900., 100., 2), (100., 1200., 1), (900., 1100., 1)] {
        let before = on_the_left(&layout);
        let window = if from < 640. { before } else { 3 - before };
        check_ops_on_layout(
            &mut layout,
            [
                Op::InteractiveMoveBegin {
                    window,
                    output_idx: 1,
                    px: from,
                    py: 300.,
                },
                Op::InteractiveMoveUpdate {
                    window,
                    dx: to - from,
                    dy: 0.,
                    output_idx: 1,
                    px: to,
                    py: 300.,
                },
                Op::InteractiveMoveEnd { window },
            ],
        );
        settle(&mut layout);
        assert_eq!(on_the_left(&layout), left, "from {from} to {to}");
    }
}

proptest! {
    #![proptest_config(ProptestConfig {
        cases: if std::env::var_os("RUN_SLOW_TESTS").is_none() { 64 } else { ProptestConfig::default().cases },
        ..ProptestConfig::default()
    })]

    #[test]
    fn random_operations_dont_panic(
        display in super::arbitrary_column_display(),
        ops: Vec<Op>,
    ) {
        check_ops_with_options(options_for(display), ops);
    }
}
