fn main() {
    println!("cargo:rustc-check-cfg=cfg(have_libinput_plugin_system)");
    if pkg_config::Config::new()
        .atleast_version("1.30.0")
        .probe("libinput")
        .is_ok()
    {
        println!("cargo:rustc-cfg=have_libinput_plugin_system")
    }
    horyzon();
}

/// Horyzon: how the windows share the screen is decided in C++, see `src/layout/dwindle/mod.rs`.
fn horyzon() {
    let from = "../../nucleo/src";
    let out = std::env::var("OUT_DIR").unwrap();
    let run = |program: &str, args: &[&str]| {
        let status = std::process::Command::new(program).args(args).status();
        assert!(status.is_ok_and(|s| s.success()), "{program} {args:?}");
    };
    let library = format!("{out}/libhoryzon-reparto.a");
    let _ = std::fs::remove_file(&library);
    for name in ["arbol", "puente"] {
        let (code, object) = (format!("{from}/reparto/{name}.cpp"), format!("{out}/{name}.o"));
        let flags = ["-std=c++23", "-O2", "-fPIC", "-D_GLIBCXX_ASSERTIONS", "-I", from];
        run("g++", &[&flags[..], &["-c", &code, "-o", &object]].concat());
        run("ar", &["qcs", &library, &object]);
    }
    println!("cargo:rerun-if-changed={from}/reparto");
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rustc-link-search=native={out}");
    println!("cargo:rustc-link-lib=static=horyzon-reparto");
    println!("cargo:rustc-link-lib=stdc++");
}
