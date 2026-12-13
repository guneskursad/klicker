// Embeds the app icon as resource 1: the exe icon, and the tray icon via Icon::from_resource(1, ..).
fn main() {
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let mut res = winresource::WindowsResource::new();
    res.set_icon("assets/klicker.ico");
    match res.compile() {
        Ok(()) => {}
        // A cross-compile check from macOS or Linux may lack a resource compiler; release builds run on Windows.
        Err(e) if !cfg!(windows) => println!("cargo:warning=icon not embedded: {e}"),
        Err(e) => panic!("embed icon resource: {e}"),
    }
}
