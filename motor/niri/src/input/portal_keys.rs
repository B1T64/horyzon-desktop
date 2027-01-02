// SPDX-License-Identifier: GPL-3.0-or-later
//! Horyzon: letting go of the keys that are held for an application in the background.

use niri_config::{Action, BoundAction};
use smithay::backend::input::InputTime;

use crate::niri::State;

impl State {
    /// Tells the portal that its keys were released, even if they are still held.
    ///
    /// For right before changing them: the portal forgets the old ones first, and the application
    /// would never find out that the key was released. Its microphone would stay open.
    pub(super) fn release_portal_keys(&mut self, time: InputTime) {
        let held: Vec<_> = self
            .niri
            .pending_release_binds
            .extract_if(|_, bind| {
                let BoundAction::Both { release, .. } = &bind.action else {
                    return false;
                };
                matches!(release, Action::GlobalShortcutDeactivateAction(_))
            })
            .collect();
        for (_, bind) in held {
            self.handle_bind(bind, false, time);
        }
    }
}
