fn main() {
    println!("cargo:rerun-if-changed=net.c");
    println!("cargo:rerun-if-changed=memory.c");
    println!("cargo:rerun-if-changed=../../.build/next/libslirp.h");
    cc::Build::new()
        .file("net.c")
        .file("memory.c")
        .include("../../.build/next")
        .flag("-Wno-unused-parameter")
        .compile("net");
    println!("cargo:rerun-if-env-changed=QB_INQUILINE_APP");
    let app = std::env::var("QB_INQUILINE_APP").expect("Use build.command");
    assert!(!app.is_empty(), "Run doctor.command to locate Inquiline");
    println!("cargo:rustc-link-search=native={app}/Contents/Frameworks");
    println!("cargo:rustc-link-lib=slirp.0");
    println!("cargo:rustc-link-arg=-Wl,-rpath,{app}/Contents/Frameworks");
}
