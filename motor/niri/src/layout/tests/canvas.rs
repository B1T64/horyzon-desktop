// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: a workspace without borders.

use super::*;
use crate::layout::canvas::View;

fn options() -> Options {
    Options {
        layout: niri_config::Layout {
            default_column_display: ColumnDisplay::Dwindle,
            gaps: 0.,
            ..Default::default()
        },
        ..Default::default()
    }
}

fn open(id: usize) -> Op {
    let params = TestWindowParams::new(id);
    Op::AddWindow { params }
}

fn settle(layout: &mut Layout<TestWindow>) {
    let ids: Vec<_> = layout.windows().map(|(_, win)| *win.id()).collect();
    check_ops_on_layout(layout, ids.into_iter().map(Op::Communicate));
    check_ops_on_layout(layout, [Op::CompleteAnimations]);
}

fn run(layout: &mut Layout<TestWindow>, op: Op) {
    check_ops_on_layout(layout, [op]);
    settle(layout);
}

/// Three windows that share a 1280×720 screen: one on the left half, two on the right.
fn three() -> Layout<TestWindow> {
    let mut layout = check_ops_with_options(options(), [Op::AddOutput(1)]);
    for id in 1..=3 {
        run(&mut layout, open(id));
    }
    layout
}

fn on_canvas() -> Layout<TestWindow> {
    let mut layout = three();
    run(&mut layout, Op::SetCanvas(true));
    layout
}

/// Where each window is on the screen: id, x, y, width and height.
fn seen(layout: &Layout<TestWindow>) -> Vec<(usize, i32, i32, i32, i32)> {
    let workspace = layout.active_workspace().unwrap();
    let zoom = workspace.floating().canvas_zoom();
    let mut rv: Vec<_> = workspace
        .tiles_with_render_positions()
        .map(|(tile, pos, _)| {
            let (loc, size) = (pos + tile.visual_window_rect().loc, tile.visual_window_rect().size);
            let px = |x: f64| (x * zoom).round() as i32;
            (*tile.window().id(), px(loc.x), px(loc.y), px(size.w), px(size.h))
        })
        .collect();
    rv.sort();
    rv
}

fn place(layout: &Layout<TestWindow>, id: usize) -> (i32, i32) {
    let all = seen(layout);
    let window = all.iter().find(|window| window.0 == id).unwrap();
    (window.1, window.2)
}

fn view(layout: &Layout<TestWindow>) -> View {
    layout.active_workspace().unwrap().canvas().unwrap()
}

fn look(x: f64, y: f64, zoom: f64) -> Op {
    Op::SetCanvasView { x, y, zoom, animate: false }
}

fn move_to(id: usize, x: f64, y: f64) -> Op {
    Op::MoveFloatingWindow {
        id: Some(id),
        x: PositionChange::SetFixed(x),
        y: PositionChange::SetFixed(y),
        animate: false,
    }
}

const THREE: [(usize, i32, i32, i32, i32); 3] =
    [(1, 0, 0, 640, 720), (2, 640, 0, 640, 360), (3, 640, 360, 640, 360)];

#[test]
fn nothing_moves_when_turning_it_on_or_off() {
    let mut layout = three();
    assert_eq!(seen(&layout), THREE);
    for on in [true, false, true, false] {
        run(&mut layout, Op::SetCanvas(on));
        assert_eq!(seen(&layout), THREE, "on: {on}");
        let workspace = layout.active_workspace().unwrap();
        assert!(workspace.windows().all(|window| workspace.is_floating(window.id()) == on));
        assert_eq!(layout.focus().map(|window| *window.id()), Some(3));
    }
}

#[test]
fn windows_can_be_anywhere_and_the_view_goes_to_them() {
    let mut layout = on_canvas();
    run(&mut layout, move_to(1, -5000., 3000.));
    assert_eq!(place(&layout, 1), (-5000, 3000));
    assert_eq!(view(&layout), View::new((0., 0.).into(), 1.));

    run(&mut layout, look(-5100., 2900., 1.));
    assert_eq!(place(&layout, 1), (100, 100));
    assert_eq!(place(&layout, 2), (5740, -2900));

    // From twice as far, everything is twice as close.
    run(&mut layout, look(-5100., 2900., 0.5));
    assert_eq!(seen(&layout)[0], (1, 50, 50, 320, 360));

    // Getting the focus with the keyboard goes to look for it, as close as it was.
    run(&mut layout, Op::FocusWindow(2));
    assert_eq!(place(&layout, 2), (480, 270));
    assert_eq!(view(&layout).zoom, 0.5);

    // But the view doesn't move if the window was already there.
    let before = view(&layout);
    run(&mut layout, Op::FocusWindow(3));
    assert_eq!(view(&layout), before);
}

#[test]
fn clicks_land_where_the_window_is_seen() {
    let mut layout = on_canvas();
    let under = |layout: &Layout<TestWindow>, x: f64, y: f64| {
        let workspace = layout.active_workspace().unwrap();
        workspace.window_under((x, y).into()).map(|(window, hit)| (*window.id(), hit))
    };

    run(&mut layout, look(600., 0., 1.));
    let (id, hit) = under(&layout, 50., 10.).unwrap();
    assert_eq!(id, 2);
    assert_eq!(hit, HitType::Input { win_pos: (40., 0.).into() });

    // From far away they can be grabbed, but not used.
    run(&mut layout, look(0., 0., 0.5));
    let (id, hit) = under(&layout, 330., 10.).unwrap();
    assert_eq!(id, 2);
    assert_eq!(hit, HitType::Activate { is_tab_indicator: false });
    assert_eq!(under(&layout, 700., 10.), None);
}

#[test]
fn the_wheel_keeps_what_is_under_the_pointer_and_stops_at_real_size() {
    let mut layout = on_canvas();
    let pointer = Point::from((900., 500.));
    run(&mut layout, look(100., 50., 1.));
    let before = view(&layout).to_plane(pointer);
    for _ in 0..3 {
        run(&mut layout, Op::ZoomCanvas { factor: 0.8, x: pointer.x, y: pointer.y });
        let after = view(&layout).to_plane(pointer);
        assert!((after.x - before.x).abs() < 0.001 && (after.y - before.y).abs() < 0.001);
    }
    assert!(view(&layout).zoom < 0.6);
    for _ in 0..9 {
        run(&mut layout, Op::ZoomCanvas { factor: 1.25, x: pointer.x, y: pointer.y });
    }
    assert_eq!(view(&layout).zoom, 1.);
}

#[test]
fn there_is_always_something_in_sight() {
    let mut layout = on_canvas();
    run(&mut layout, look(1e6, -1e6, 1.));
    assert_eq!(view(&layout).pos, Point::from((1280., -720.)));
}

#[test]
fn fullscreen_comes_back_to_its_place() {
    let mut layout = on_canvas();
    run(&mut layout, move_to(2, 2000., 100.));
    run(&mut layout, look(1900., 0., 1.));
    run(&mut layout, Op::FullscreenWindow(2));
    assert_eq!(seen(&layout)[1], (2, 0, 0, 1280, 720));
    run(&mut layout, Op::FullscreenWindow(2));
    assert_eq!(seen(&layout)[1], (2, 100, 100, 640, 360));
}

#[test]
fn new_windows_open_in_sight_and_not_on_top_of_each_other() {
    let mut layout = on_canvas();
    run(&mut layout, look(1000., 0., 1.));
    run(&mut layout, open(4));
    run(&mut layout, open(5));
    let (four, five) = (place(&layout, 4), place(&layout, 5));
    assert_eq!(four, (590, 260));
    assert_eq!(five, (630, 300));
}

#[test]
fn leaving_for_another_workspace_tiles_again() {
    let mut layout = on_canvas();
    run(&mut layout, look(300., 0., 1.));
    run(
        &mut layout,
        Op::MoveWindowToWorkspace { window_id: Some(2), workspace_idx: 1 },
    );
    run(&mut layout, Op::FocusWorkspace(1));
    assert_eq!(seen(&layout), [(2, 0, 0, 1280, 720)]);
    assert!(!layout.active_workspace().unwrap().is_floating(&2));

    // And it floats when it comes back.
    run(
        &mut layout,
        Op::MoveWindowToWorkspace { window_id: Some(2), workspace_idx: 0 },
    );
    run(&mut layout, Op::FocusWorkspace(0));
    assert!(layout.active_workspace().unwrap().is_floating(&2));
}

fn floating(id: usize, parent_id: Option<usize>) -> Op {
    let params = TestWindowParams { is_floating: true, parent_id, ..TestWindowParams::new(id) };
    Op::AddWindow { params }
}

#[test]
fn floating_windows_stay_on_the_screen_and_dialogs_go_with_their_window() {
    let mut layout = three();
    run(&mut layout, floating(4, None));
    let four = place(&layout, 4);
    run(&mut layout, Op::SetCanvas(true));
    run(&mut layout, floating(5, Some(1)));
    let five = place(&layout, 5);
    run(&mut layout, look(100., 0., 1.));
    assert_eq!(place(&layout, 4), four);
    assert_eq!(place(&layout, 5), (five.0 - 100, five.1));

    // It is on top, and it can be used from far away too.
    run(&mut layout, look(0., 0., 0.5));
    assert_eq!(layout.active_workspace().unwrap().canvas().unwrap().zoom, 0.5);
    let pos = Point::from((f64::from(four.0) + 5., f64::from(four.1) + 5.));
    let workspace = layout.active_workspace().unwrap();
    let (window, hit) = workspace.window_under(pos).unwrap();
    assert_eq!(*window.id(), 4);
    assert!(matches!(hit, HitType::Input { .. }));

    // Sending it to the plane and back doesn't move it.
    run(&mut layout, look(300., 50., 1.));
    for _ in 0..2 {
        run(&mut layout, Op::ToggleWindowFloating { id: Some(4) });
        assert_eq!(place(&layout, 4), four);
    }
}

#[test]
fn several_windows_can_be_placed_at_once_without_animating() {
    let mut layout = on_canvas();
    run(&mut layout, floating(4, None));
    let four = place(&layout, 4);
    let workspace = layout.workspaces_mut().next().unwrap();
    for (id, x) in [(1, -500.), (2, 2000.), (4, 7.)] {
        workspace.floating_mut().place_on_canvas(&id, Point::from((x, 90.)));
    }
    layout.verify_invariants();
    assert_eq!(place(&layout, 1), (-500, 90));
    assert_eq!(place(&layout, 2), (2000, 90));
    assert_eq!(place(&layout, 4), four, "it isn't on the plane");
}

/// Whether each window floats, by id.
fn floats(layout: &Layout<TestWindow>, id: usize) -> bool {
    layout.workspaces().any(|(_, _, ws)| ws.is_floating(&id))
}

#[test]
fn windows_that_fill_the_screen_come_and_go_between_workspaces() {
    // Alone, and with its column: in both cases the other workspace has borders.
    for op in [
        Op::MoveWindowToWorkspace { window_id: None, workspace_idx: 1 },
        Op::MoveColumnToWorkspaceDown(true),
    ] {
        let mut layout = on_canvas();
        run(&mut layout, Op::MaximizeWindowToEdges { id: Some(1) });
        run(&mut layout, Op::FocusWindow(1));
        run(&mut layout, op);
        run(&mut layout, Op::MaximizeWindowToEdges { id: Some(1) });
        assert!(!floats(&layout, 1));

        // And back, as a column.
        run(&mut layout, Op::MoveColumnToWorkspaceUp(true));
        assert!(floats(&layout, 1));
    }
}

#[test]
fn resizing_a_maximized_window_takes_it_back_to_the_plane() {
    let mut layout = on_canvas();
    run(&mut layout, Op::MaximizeWindowToEdges { id: Some(1) });
    assert!(!floats(&layout, 1));
    run(&mut layout, Op::SetWindowWidth { id: Some(1), change: SizeChange::SetFixed(500) });
    run(&mut layout, Op::Refresh { is_active: true });
    assert!(floats(&layout, 1));

    // Even if it fills the screen again before there is time to take it back.
    for op in [
        Op::MaximizeWindowToEdges { id: Some(1) },
        Op::SetWindowWidth { id: Some(1), change: SizeChange::SetFixed(500) },
        Op::FullscreenWindow(1),
    ] {
        run(&mut layout, op);
    }
    assert!(!floats(&layout, 1));
    run(&mut layout, Op::FullscreenWindow(1));
    run(&mut layout, Op::Refresh { is_active: true });
    assert!(floats(&layout, 1));
}

#[test]
fn nothing_gets_so_far_that_numbers_stop_working() {
    for far in [1e18, f64::MAX] {
        let mut layout = on_canvas();
        let workspace = layout.workspaces_mut().next().unwrap();
        workspace.floating_mut().place_on_canvas(&1, Point::from((far, far)));
        workspace.floating_mut().place_on_canvas(&2, Point::from((-far, -far)));
        // The usual request can send them there too.
        let (x, y) = (PositionChange::SetFixed(far), PositionChange::SetFixed(far));
        run(&mut layout, Op::MoveFloatingWindow { id: Some(3), x, y, animate: true });
        for pos in [far, -far] {
            for zoom in [1., 0.1] {
                run(&mut layout, look(pos, pos, zoom));
                let pos = view(&layout).pos;
                assert!(pos.x.abs() < 1e7 && pos.y.abs() < 1e7, "{pos:?}");
            }
        }
        // New windows look for a place that isn't taken.
        run(&mut layout, look(far, far, 1.));
        for id in 4..=6 {
            run(&mut layout, open(id));
        }
        run(&mut layout, Op::SetCanvas(false));
    }
}
