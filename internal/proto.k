namespace proto;
import std;
struct Field { tag: i64 = 0, number: i64 = -1, start: i64 = 0, end: i64 = 0, }
struct Message { fields: Field[64] = [Field { .. }; 64], n: i64 = 0, }
inline fn read_uint(s: const u8[:], at: i64&) -> i64 {
    var value = 0; let slen = s.len; var p = at;
    for i in 9 { if p < 0 || p >= slen { return -1; } let c: i64 = s[p]; p += 1; value |= (c & 127) << (7 * i); if c < 128 { at = p; return value; } } return -1;
}
inline fn parse(s: const u8[:], m: Message&) -> bool {
    var cnt = 0; var at = 0; let slen = s.len;
    while at < slen {
        let key = read_uint(s, at); if key < 8 || key > 4294967295 || cnt >= 64 { return false; }
        let wire = key & 7; var f = Field { tag: key >> 3, .. };
        if wire == 0 { f.number = read_uint(s, at); if f.number < 0 { return false; } }
        else if wire == 2 {
            let n = read_uint(s, at); if n < 0 || n > slen - at { return false; } f.start = at; at += n; f.end = at;
        } else { return false; }
        m.fields[cnt] = f; cnt += 1;
    }
    m.n = cnt; return true;
}
inline fn count(m: const Message&, tag: i64) -> i64 {
    var n = 0; let cnt = min(m.n, 64);
    for i in cnt { if m.fields[i & 63].tag == tag { n += 1; } }
    return n;
}
inline fn number(m: const Message&, tag: i64, index: i64) -> i64 {
    var n = 0; let cnt = min(m.n, 64);
    for i in cnt { let f = m.fields[i & 63]; if f.tag == tag { if n == index { return f.number; } n += 1; } }
    return -1;
}
inline fn get(s: const u8[:], m: const Message&, tag: i64, index: i64) -> const u8[:] {
    var n = 0; let cnt = min(m.n, 64);
    for i in cnt { let f = m.fields[i & 63]; if f.tag == tag { if n == index && f.start >= 0 && f.start <= f.end && f.end <= s.len { return s[f.start..f.end]; } n += 1; } }
    return "";
}
inline fn width(value: const u8[:]) -> i64 {
    var info = Message { .. }; var ty = Message { .. }; var tensor = Message { .. }; var shape = Message { .. }; var dim = Message { .. };
    if !parse(value, info) { return -1; }
    let data = get(value, info, 2, 0); if !parse(data, ty) { return -1; }
    let desc = get(data, ty, 1, 0); if !parse(desc, tensor) || number(tensor, 1, 0) != 1 { return -1; }
    let axes = get(desc, tensor, 2, 0); if !parse(axes, shape) || count(shape, 1) != 2 { return -1; }
    if !parse(get(axes, shape, 1, 0), dim) || number(dim, 1, 0) != 1 { return -1; }
    if !parse(get(axes, shape, 1, 1), dim) { return -1; } return number(dim, 1, 0);
}
