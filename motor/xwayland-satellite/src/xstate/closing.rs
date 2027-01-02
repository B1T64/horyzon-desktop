// SPDX-License-Identifier: MPL-2.0
//! Horyzon: tells the desktop about windows that were asked to close.
//!
//! The compositor only sees this process, so it can't tell which program a window belongs to, nor
//! whether that program hangs: pings of the Wayland side are answered here. The program in
//! `XWLS_CLOSE_COMMAND` is told both, as `closing|unresponsive|answered PID TITLE`.

use log::warn;
use std::process::Command;
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender, channel};
use std::time::{Duration, Instant};

/// How long a program has to answer `_NET_WM_PING`. Asking whether to save doesn't count as
/// hanging: the program still answers.
const ANSWER_TIMEOUT: Duration = Duration::from_secs(5);

/// A window that was asked to close. Drop it when the program answers or the window goes away.
pub struct Closing(Sender<()>);

impl Closing {
    /// `pinged`: whether the program said it answers pings. If it doesn't, nobody can know.
    pub fn new(pid: u32, title: String, pinged: bool) -> Option<Self> {
        let command = std::env::var("XWLS_CLOSE_COMMAND").ok()?;
        let (sender, receiver) = channel();
        std::thread::spawn(move || {
            watch(&receiver, pinged, |what| run(&command, what, pid, &title))
        });
        Some(Self(sender))
    }

    /// It was asked again.
    pub fn again(&self) {
        let _ = self.0.send(());
    }
}

fn watch(again: &Receiver<()>, pinged: bool, tell: impl Fn(&str)) {
    tell("closing");
    let deadline = Instant::now() + ANSWER_TIMEOUT;
    while pinged {
        match again.recv_timeout(deadline.saturating_duration_since(Instant::now())) {
            Ok(()) => tell("closing"),
            Err(RecvTimeoutError::Disconnected) => return,
            Err(RecvTimeoutError::Timeout) => break,
        }
    }
    if pinged {
        tell("unresponsive");
    }
    while again.recv().is_ok() {
        tell("closing");
        if pinged {
            tell("unresponsive");
        }
    }
    if pinged {
        tell("answered");
    }
}

fn run(command: &str, what: &str, pid: u32, title: &str) {
    let status = Command::new("sh")
        .args(["-c", command, "sh", what, &pid.to_string(), title])
        .status();
    if let Err(e) = status {
        warn!("Failed to run {command:?}: {e}");
    }
}
