# Native Apple components in Rune on macOS

Use this guide when the user wants a real Apple control, not just a Mac-like
appearance. First settle [component reuse](../SKILL.md#ask-about-native-component-reuse).
This guide targets Rune [f61a4bb4bc17](https://github.com/anomalyco/rune/tree/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6).
The bundled task list predates this hosting API. Check the app's checkout for
`NativeView`, `El::native_view` and `rune::raw_window_handle` before using it.
If absent, explain the version gap and ask before upgrading. Never substitute
a drawn imitation for a requested system control without agreement.

## Choose the smallest integration

| User needs | Use |
| --- | --- |
| Edit and Window menus, traffic lights, context menu | Rune's `App::standard_menus()`, `Titlebar` and `Tx::popup_menu`. Keep system key equivalents and responder handling. |
| Open or Save panel | Enable `native-file-dialog`; call `tx.open_file` or `tx.save_file` from a handler and handle cancellation in the callback. |
| Vibrancy or glass behind content | [System materials](upstream/rune/system-materials.md), not a second interactive control. |
| A real checkbox, search field, map or web view inside the layout | Host an `NSButton`, `NSSearchField`, `MKMapView` or `WKWebView` as an `NSView` child. |
| An existing SwiftUI component | Wrap it in [`NSHostingView`](https://developer.apple.com/documentation/swiftui/nshostingview) and attach that view to the same container. |
| A portable custom control | Keep the chosen Rune or rune-kit stack. A kit button is drawn by Rune, not an `NSButton`. |

## Organize according to the user's answer

**Reusable:** follow the app's component conventions, for example
`src/components/macos/checkbox.rs` with a small export from `macos/mod.rs`.
Keep the slot, retained child, action target, updates and teardown together.
Accept a stable key, title, checked/enabled values and a typed change callback;
keep domain decisions in the screen. Test two instances with independent state.
Reuse the wrapper, never the same `NSView` or slot across instances.

**Screen-local:** keep the adapter private beside that screen. Use the same
lifetime and input rules. Don't introduce a shared registry or new crate.

In both cases, gate the Apple module and dependencies with `target_os = "macos"`.
Keep platform types out of shared domain state. On other targets use an
equivalent keyed Rune control wired to the same action, or omit a Mac-only
feature deliberately. `NativeView::is_supported()` is not a macOS check.

## Mount an AppKit checkbox

Keep Rune's default `full-runtime` and `desktop-shell` enabled. For this
revision, add the bindings only on macOS, replacing `<rev>` with **the same
SHA as `rune`**:

```toml
[target.'cfg(target_os = "macos")'.dependencies]
rune-objc = { git = "https://github.com/anomalyco/rune", rev = "<rev>", features = ["app-kit", "foundation", "core-graphics"] }
```

Create `NativeView::new()` once per mounted instance on the AppKit main
thread. Store it in UI state. Call `checkbox_host` from the Rune view, and
`install_checkbox` once from main-thread setup, **not** on each view rebuild.
An ordinary `NSButton` can attach before presentation. For a child that needs
a window, defer installation until `slot.in_window()` is true.

This is the mount boundary, not a complete app. The caller must own a live
Objective-C target implementing the supplied selector (one object sender,
void return, e.g. `showCompletedChanged:`) until disconnected. The slot owns
its container; the handle borrows it, so retain the `NSView` rather than
taking ownership of the raw pointer.

```rust
use rune::{El, NativeView, el};
use rune::raw_window_handle::{HasWindowHandle, RawWindowHandle};
use rune_objc::{AnyObject, NSString, Retained, Sel};
use rune_objc::app_kit::{NSButton, NSView};
use rune_objc::foundation::NSThread;

pub fn checkbox_host(slot: &NativeView) -> El {
    el().key("show-completed").size(180.0, 28.0).native_view(slot)
}

pub unsafe fn install_checkbox(
    slot: &NativeView,
    target: &AnyObject,
    action: Sel,
    checked: bool,
) -> Option<Retained<NSButton>> {
    assert!(NSThread::is_main_thread());
    let handle = slot.window_handle().ok()?;
    let RawWindowHandle::AppKit(mac) = handle.as_raw() else {
        return None;
    };
    let parent = unsafe { Retained::retain_raw(mac.ns_view.as_ptr().cast::<NSView>()) }?;
    let title = NSString::from_str("Show completed");
    let button = unsafe { NSButton::checkbox_with_title(&title, Some(target), Some(action)) };
    button.set_state(if checked { 1 } else { 0 });
    button.set_frame(parent.bounds());
    parent.add_subview(&button);
    Some(button)
}
```

The key and title above are screen-local examples. Parameterize both for a
reusable wrapper. If installation returns `None`, don't leave an empty live
control: check `is_backed()`, thread and features, then use the agreed fallback.

1. **Apple → Rune.** In the action read `sender.state() == 1` and send the
   value through `handle.update(move |state, _| state.show_completed = value)`.
   Capture the value, never the `NSButton` or slot. Don't unwind across the
   Objective-C boundary. See Rune's [target registration and cleanup](https://github.com/anomalyco/rune/blob/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6/crates/rune-shell/src/file_dialog/macos/live.rs).
2. **Rune → Apple.** On a state change, synchronize `set_state` and
   `set_enabled` on the main thread without sending an action back. Keep
   one source of truth; a keyboard command must update the same control.
3. **Teardown.** AppKit doesn't retain the action target for you. On the
   main thread clear `set_action(None)` and `set_target(None)` in the adapter's
   unsafe boundary, call `remove_from_superview()`, then release child and
   target. Avoid a target retaining its owner. Hiding a slot isn't destruction.

For SwiftUI, keep a single `NSHostingView` on the main actor. Let a small Swift
bridge own it, update `rootView` or its observable model, and return typed
events to Rust. Balance any retained opaque handle with one release. Don't
start a second application event loop or use the iOS `UIView` bridge.

## Verify the boundary

- Rune sizes direct children to the slot. For several controls, attach one
  container and lay them out inside it. Default `native_view` sits above the
  canvas; use `native_view_under` when Rune overlays must draw over it.
  Check scroll clips, rounded corners, resize, modals and pointer routing.
- Headless: assert the host key and rect, `Runtime::native_views()` count and
  placement, and domain changes from the action. The PNG and Rune tree don't
  prove a child drew or received input.
- On a Mac: check click, Space, Tab and Shift-Tab into and out of the control
  with keyboard navigation enabled, VoiceOver name/value exactly once, light
  and dark appearance, and reopening without duplicate callbacks. For a text
  field also test IME and Edit commands. Report what was actually run.

Source: [slot lifecycle](https://github.com/anomalyco/rune/blob/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6/crates/rune-shell/src/native_view/mod.rs),
[placement and focus](https://github.com/anomalyco/rune/blob/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6/crates/rune-el/src/el/rare/native_view.rs),
[AppKit tests](https://github.com/anomalyco/rune/blob/f61a4bb4bc17b3c75a8f19c66800d7623c876fc6/crates/rune/src/native_view/macos_tests.rs).
