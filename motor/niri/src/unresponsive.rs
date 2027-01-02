// SPDX-License-Identifier: GPL-3.0-only
//! Horyzon: windows that were asked to close and whose program doesn't answer.
//!
//! Every close request goes with a ping. A program that asks whether to save still answers it, so
//! only the ones that really hang are marked. The desktop decides what to do; nothing is killed
//! here.

use std::cell::Cell;
use std::time::Duration;

use calloop::timer::{TimeoutAction, Timer};
use smithay::utils::{Serial, SERIAL_COUNTER};
use smithay::wayland::shell::xdg::{ShellClient, ToplevelSurface};
use smithay::wayland::shell::PingError;

use crate::niri::State;

/// How long a program has to answer.
const ANSWER_TIMEOUT: Duration = Duration::from_secs(5);

/// The ping that a client didn't answer yet.
#[derive(Default)]
struct PendingPing(Cell<Option<Serial>>);

fn pending_ping(client: &ShellClient) -> Option<Serial> {
    let get = |data: &mut smithay::utils::user_data::UserDataMap| {
        data.get::<PendingPing>().and_then(|ping| ping.0.get())
    };
    client.with_data(get).ok().flatten()
}

fn set_pending_ping(client: &ShellClient, serial: Option<Serial>) {
    let _ = client.with_data(|data| {
        data.get_or_insert(PendingPing::default).0.set(serial);
    });
}

impl State {
    pub fn close_window(&mut self, toplevel: &ToplevelSurface) {
        toplevel.send_close();

        let client = toplevel.client();
        let serial = SERIAL_COUNTER.next_serial();
        let serial = match client.send_ping(serial) {
            Ok(()) => serial,
            Err(PingError::PingAlreadyPending(serial)) => serial,
            Err(PingError::DeadSurface) => return,
        };
        set_pending_ping(&client, Some(serial));
        // Asked again: tell about it again.
        self.set_unresponsive(toplevel, false);

        let toplevel = toplevel.clone();
        let timer = Timer::from_duration(ANSWER_TIMEOUT);
        let res = self
            .niri
            .event_loop
            .insert_source(timer, move |_, _, state| {
                if pending_ping(&toplevel.client()) == Some(serial) {
                    state.set_unresponsive(&toplevel, true);
                }
                TimeoutAction::Drop
            });
        if let Err(err) = res {
            warn!("error waiting for the answer of a window: {err:?}");
        }
    }

    pub fn client_answered(&mut self, client: &ShellClient) {
        set_pending_ping(client, None);
        self.niri.layout.with_windows_mut(|mapped, _| {
            if mapped.is_unresponsive() && mapped.toplevel().client() == *client {
                mapped.set_unresponsive(false);
            }
        });
    }

    fn set_unresponsive(&mut self, toplevel: &ToplevelSurface, unresponsive: bool) {
        self.niri.layout.with_windows_mut(|mapped, _| {
            if mapped.toplevel() == toplevel {
                mapped.set_unresponsive(unresponsive);
            }
        });
    }
}
