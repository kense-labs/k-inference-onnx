namespace proto;
import std;
struct Field { tag: i64 = 0, number: i64 = -1, start: i64 = 0, end: i64 = 0, }
struct Message { fields: Field[64] = [Field { .. }; 64], n: i64 = 0, }
fn read_uint(s: const u8[:], at: i64&) -> i64 {
    var value = 0;
    for i in 9 { if at >= s.len { return -1; } let c: i64 = s[at]; at += 1; value |= (c & 127) << (7 * i); if c < 128 { return value; } } return -1;
}
fn parse(s: const u8[:], m: Message&) -> bool {
    m.n = 0; var at = 0;
    while at < s.len {
        let key = read_uint(s, at); if key < 8 || key > 4294967295 || m.n >= 64 { return false; }
        let wire = key % 8; var f = Field { tag: key / 8, .. };
        if wire == 0 { f.number = read_uint(s, at); if f.number < 0 { return false; } }
        else if wire == 2 {
            let n = read_uint(s, at); if n < 0 || n > s.len - at { return false; } f.start = at; at += n; f.end = at;
        } else { return false; }
        m.fields[m.n] = f; m.n += 1;
    }
    return true;
}
fn count(m: const Message&, tag: i64) -> i64 { var n = 0; for i in m.n { if m.fields[i].tag == tag { n += 1; } } return n; }
fn number(m: const Message&, tag: i64, index: i64) -> i64 {
    var n = 0; for i in m.n { let f = m.fields[i]; if f.tag == tag { if n == index { return f.number; } n += 1; } } return -1;
}
fn get(s: const u8[:], m: const Message&, tag: i64, index: i64) -> const u8[:] {
    var n = 0; for i in m.n { let f = m.fields[i]; if f.tag == tag { if n == index && f.end <= s.len { return s[f.start..f.end]; } n += 1; } } return "";
}
fn width(value: const u8[:]) -> i64 {
    var info = Message { .. }; var ty = Message { .. }; var tensor = Message { .. }; var shape = Message { .. }; var dim = Message { .. };
    if !parse(value, info) { return -1; }
    let data = get(value, info, 2, 0); if !parse(data, ty) { return -1; }
    let desc = get(data, ty, 1, 0); if !parse(desc, tensor) || number(tensor, 1, 0) != 1 { return -1; }
    let axes = get(desc, tensor, 2, 0); if !parse(axes, shape) || count(shape, 1) != 2 { return -1; }
    if !parse(get(axes, shape, 1, 0), dim) || number(dim, 1, 0) != 1 { return -1; }
    if !parse(get(axes, shape, 1, 1), dim) { return -1; } return number(dim, 1, 0);
}
