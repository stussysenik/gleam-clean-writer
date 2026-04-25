// ============================================================
// MAIN — Entry point ensuring all modules compile
// Host imports init/update/view directly from compiled JS.
// ============================================================

import state
import view
import stream

pub fn main() {
  let _ = state.init()
  let _ = view.view(_)
  let _ = stream.subject()
  Nil
}
