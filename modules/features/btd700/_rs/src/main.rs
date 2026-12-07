//! btd700 — connect the headset to a Sennheiser BTD 700 dongle. std only, no crates.
//!
//!   btd700 connect [secs]   reconnect the paired headset, wait until it is up (default 30)
//!   btd700 disconnect       drop the headset link
//!   btd700 status           dongle state
//!
//! Exit: 0 ok, 1 dongle error / timeout, 2 usage, 3 dongle not plugged in.
//! Protocol (from sobalap/btd700ctl): 64-byte HID reports on the interface with usage
//! page 0xFFA2. Host sends [0x34, 0xFE, cmd, len, args..], dongle answers [0x34, 0xFF, cmd, ..].
use std::fs::{self, File, OpenOptions};
use std::io::{ErrorKind, Read, Write};
use std::os::unix::fs::OpenOptionsExt;
use std::process::exit;
use std::thread::sleep;
use std::time::{Duration, Instant};

const GET_STATE: u8 = 0x06;
const SET_CONNECT: u8 = 0x14;
const STATES: [&str; 5] = ["none", "disconnected", "connected", "streaming audio", "streaming voice"];

fn die(code: i32, msg: &str) -> ! {
    eprintln!("btd700: {msg}");
    exit(code)
}

/// The dongle's control hidraw node: VID:PID 3542:3001 and usage page 0xFFA2 (06 A2 FF).
fn open() -> File {
    for e in fs::read_dir("/sys/class/hidraw").into_iter().flatten().flatten() {
        let dev = e.path().join("device");
        let uevent = fs::read_to_string(dev.join("uevent")).unwrap_or_default();
        let desc = fs::read(dev.join("report_descriptor")).unwrap_or_default();
        if uevent.contains("00003542:00003001") && desc.windows(3).any(|w| w == [0x06, 0xA2, 0xFF]) {
            let path = format!("/dev/{}", e.file_name().to_string_lossy());
            return OpenOptions::new().read(true).write(true).custom_flags(0o4000) // O_NONBLOCK
                .open(&path).unwrap_or_else(|err| die(1, &format!("{path}: {err}")));
        }
    }
    die(3, "dongle not plugged in")
}

/// Send a command, return the dongle's answer (events in between are skipped).
fn cmd(dev: &mut File, cmd: u8, args: &[u8]) -> [u8; 64] {
    let mut pkt = [0u8; 64];
    pkt[..4].copy_from_slice(&[0x34, 0xFE, cmd, args.len() as u8]);
    pkt[4..4 + args.len()].copy_from_slice(args);
    dev.write_all(&pkt).unwrap_or_else(|e| die(1, &format!("write: {e}")));
    let end = Instant::now() + Duration::from_secs(1);
    let mut buf = [0u8; 64];
    while Instant::now() < end {
        match dev.read(&mut buf) {
            Ok(n) if n >= 4 && buf[..3] == [0x34, 0xFF, cmd] => return buf,
            Ok(_) => {}
            Err(e) if e.kind() == ErrorKind::WouldBlock => sleep(Duration::from_millis(10)),
            Err(e) => die(1, &format!("read: {e}")),
        }
    }
    die(1, "no answer from the dongle")
}

fn state(dev: &mut File) -> u8 {
    cmd(dev, GET_STATE, &[])[4]
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let usage = || die(2, "usage: btd700 connect [secs] | disconnect | status");
    if !matches!(args.first().map(String::as_str), Some("connect" | "disconnect" | "status")) {
        usage()
    }
    let mut dev = open();
    match args.first().map(String::as_str) {
        Some("status") => println!("{}", STATES.get(state(&mut dev) as usize).unwrap_or(&"unknown")),
        Some("disconnect") => { cmd(&mut dev, SET_CONNECT, &[0]); }
        Some("connect") => {
            if state(&mut dev) >= 2 { return println!("already connected"); }
            let secs = args.get(1).and_then(|s| s.parse().ok()).unwrap_or(30);
            cmd(&mut dev, SET_CONNECT, &[1]);
            let end = Instant::now() + Duration::from_secs(secs);
            while Instant::now() < end {
                sleep(Duration::from_millis(250));
                if state(&mut dev) >= 2 { return println!("connected"); }
            }
            die(1, "headset did not connect (is it on and paired?)")
        }
        _ => usage(),
    }
}
