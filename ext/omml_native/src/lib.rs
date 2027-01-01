//! Omml Native Extension
//!
//! The MRI tier of omml: it compiles the engine's omml-rs crate
//! with its magnus bindings enabled.

use magnus::{Error, Ruby};

/// Initialize the Omml native extension
///
/// This sets up Omml::Native with the transport queries and the
/// parse-and-serialize round trip from omml-rs.
#[magnus::init]
fn init(ruby: &Ruby) -> Result<(), Error> {
    // The native surface is Ractor-callable: a round trip is strings in,
    // XML out, through the engine's own model and codecs. No Ruby object
    // is retained across a call.
    unsafe { rb_sys::rb_ext_ractor_safe(true) };

    omml::ruby::init(ruby)
}
