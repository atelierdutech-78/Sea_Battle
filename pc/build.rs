//! Met l'icône du jeu dans le programme Windows.
fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-changed=../icons/windows/SeaBattle.ico");
    #[cfg(windows)]
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("windows") {
        // Numéro 1 : voir met_icone dans src/fenetre.rs.
        winresource::WindowsResource::new()
            .set_icon_with_id("../icons/windows/SeaBattle.ico", "1")
            .set("ProductName", "Sea Battle")
            .set("FileDescription", "Sea Battle")
            .compile()
            .expect("icône Windows");
    }
}
