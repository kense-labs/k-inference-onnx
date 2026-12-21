namespace inference_onnx;
import std;
import os;
import binary;
import math;
import .internal.proto;
struct Stats { nodes: i64 = 0, workspace: i64 = 0, elapsed_ns: i64 = 0, }
inline fn onnx_diagnostic(rc: i64) -> const u8[:] {
    let msg = ["ok", "invalid model", "unsupported node", "invalid shape", "workspace exhausted", "non-finite value"];
    if rc < 0 || rc >= msg.len { return "unknown"; } return msg[rc];
}
inline fn load_f32le(raw: const u8[:], off: i64) -> f32 {
    let w = raw[off..off + 4];
    let bits = (w[0] as u32) | ((w[1] as u32) << 8) | ((w[2] as u32) << 16) | ((w[3] as u32) << 24);
    return binary::f32_of_bits(bits);
}
fn run_model(model: const u8[:], x: const f32[:], y: f32[:], limit: i64, stats: Stats&, error: u8[>..]&) -> i64 {
    let start = clock_ns();
    var m = proto::Message { .. }; var ops = proto::Message { .. }; var g = proto::Message { .. };
    if model.len > 4194304 || !proto::parse(model, m) || proto::number(m, 1, 0) < 3 || proto::count(m, 7) != 1 || proto::count(m, 8) != 1 { return 1; }
    let opset = proto::get(model, m, 8, 0);
    if !proto::parse(opset, ops) || proto::get(opset, ops, 1, 0).len != 0 || proto::number(ops, 2, 0) != 13 { return 1; }
    let graph = proto::get(model, m, 7, 0);
    if !proto::parse(graph, g) || proto::count(g, 11) != 1 || proto::count(g, 12) != 1 || proto::count(g, 1) < 1 { return 1; }
    let input = proto::get(graph, g, 11, 0); let output = proto::get(graph, g, 12, 0);
    if x.len < 1 || x.len > 256 || y.len < 1 || y.len > 256 || proto::width(input) != x.len || proto::width(output) != y.len { return 3; }
    if limit < 2048 { return 4; }
    var info = proto::Message { .. }; if !proto::parse(input, info) { return 1; }
    var current = str(""); current.append(proto::get(input, info, 1, 0)); if current.len == 0 { return 1; }
    var a: f32[256] = [0.0; 256]; var b: f32[256] = [0.0; 256]; var width = x.len;
    for v, i in x { if !is_finite(v) { return 5; } a[i] = v; }
    let nodes = proto::count(g, 1);
    let inits = proto::count(g, 5);
    for i in nodes {
        let node = proto::get(graph, g, 1, i); var d = proto::Message { .. }; if !proto::parse(node, d) { return 1; }
        let op = proto::get(node, d, 4, 0); let name = proto::get(node, d, 3, 0); let dest = proto::get(node, d, 2, 0);
        if (op != "MatMul" && op != "Add" && op != "Relu") || proto::count(d, 5) != 0 || proto::get(node, d, 7, 0).len != 0 {
            error.append(if name.len > 0 { name } else { op }); return 2; }
        if dest.len == 0 || proto::count(d, 2) != 1 || proto::get(node, d, 1, 0) != current[..] { return 3; }
        if op == "Relu" {
            if proto::count(d, 1) != 1 { return 3; }
            let wlim = min(width, 256);
            for j in wlim { if a[j & 255] < 0.0 { a[j & 255] = 0.0; } }
        } else {
            if proto::count(d, 1) != 2 { return 3; }
            let key = proto::get(node, d, 1, 1); var found = false;
            let is_matmul = op == "MatMul";
            for j in inits {
                let tensor = proto::get(graph, g, 5, j); var t = proto::Message { .. }; if !proto::parse(tensor, t) { return 1; }
                if proto::get(tensor, t, 8, 0) != key { continue; }
                if found || key.len == 0 || proto::number(t, 2, 0) != 1 { return 1; } found = true;
                let raw = proto::get(tensor, t, 9, 0); let cols = if is_matmul { proto::number(t, 1, 1) } else { width };
                let rows = if is_matmul { width } else { 1 };
                if cols < 1 || cols > 256 || proto::number(t, 1, 0) != width || proto::count(t, 1) != (if is_matmul { 2 } else { 1 }) || raw.len != 4 * rows * cols { return 3; }
                if is_matmul {
                    for c in cols { b[c & 255] = 0.0; }
                    for r in rows {
                        let ar = a[r & 255]; let row_base = (r * cols) << 2;
                        for c in cols {
                            let v = load_f32le(raw, row_base + (c << 2));
                            if !is_finite(v) { return 5; }
                            b[c & 255] += ar * v;
                        }
                    }
                    for c in cols { if !is_finite(b[c & 255]) { return 5; } a[c & 255] = b[c & 255]; }
                } else {
                    for c in cols {
                        let v = load_f32le(raw, c << 2);
                        if !is_finite(v) { return 5; }
                        let sum = a[c & 255] + v;
                        if !is_finite(sum) { return 5; }
                        a[c & 255] = sum;
                    }
                }
                width = cols;
            }
            if !found { return 1; }
        }
        current.resize(0); current.append(dest);
    }
    if !proto::parse(output, info) || current[..] != proto::get(output, info, 1, 0) || width != y.len { return 3; }
    for i in y.len { y[i] = a[i & 255]; }
    stats = Stats { nodes: nodes, workspace: 2048, elapsed_ns: clock_ns() - start }; return 0;
}
