namespace kv_ttl;
import std;
import .internal.ttl_log;
struct Expired { key: i64, end: i64, deadline: i64, previous: i64 }
fn ttl_diagnostic(rc: i64) -> const u8[:] {
    if rc == 8 { return "invalid expiry record"; } if rc == 9 { return "no due entries"; }
    return ttl_log::batch_diagnostic(rc);
}
// Reserve 01 for payloads and 02 for expiry records. Zero removes expiry.
fn put(log: u8[>..]&, expected: i64, revision: i64, key: const u8[:], value: const u8[:], deadline: i64) -> i64 {
    if key.len < 1 || key.len > 4095 || deadline < 0 { return 1; }
    var ops = str(""); let code = ttl_log::add_op(ops, str("\x01", key), value, false); if code != 0 { return code; }
    var stamp = str(""); if deadline > 0 { ttl_log::word(stamp, deadline >> 32); ttl_log::word(stamp, deadline); }
    let rc = ttl_log::add_op(ops, str("\x02", key), stamp, deadline == 0); if rc != 0 { return rc; }
    return ttl_log::commit_batch(log, expected, revision, ops);
}
// Sweep due records in bytewise key order, at most limit per commit.
// A delayed expiry must never remove a newer value with the same key.
fn expire_at(log: u8[>..]&, expected: i64, revision: i64, now: i64, limit: i64, out: Expired[>..]&) -> i64 {
    if now < 0 || expected < 0 || revision <= expected || limit < 1 || limit > 128 { return 1; }
    var state = ttl_log::Recovery { .. }; var rows: ttl_log::Row[>..] = [];
    let code = ttl_log::replay(log, rows, state); if code != 0 { return code; } if state.torn { return 4; } if state.latest != expected { return 3; }
    let rc = ttl_log::range_at(log, expected, "\x01", "\x03", rows); if rc != 0 { return rc; }
    var ops = str(""); var draft: Expired[>..] = []; var j = 0; var used = 0;
    for r in rows {
        if log[r.key] != 2 { continue; }
        if r.value - r.key < 2 || r.end - r.value != 8 || log[r.value] >= 128 { return 8; }
        var deadline = 0; for c in log[r.value..r.end] { deadline = (deadline << 8) | c; }
        if deadline == 0 { return 8; }
        if deadline > now || used == limit { continue; }
        let key = log[r.key + 1..r.value];
        while j < rows.len && log[rows[j].key] == 1 && compare(log[rows[j].key + 1..rows[j].value], key) < 0 { j += 1; }
        if j < rows.len && log[rows[j].key] == 1 && log[rows[j].key + 1..rows[j].value] == key && rows[j].revision == r.revision {
            if ttl_log::add_op(ops, log[rows[j].key..rows[j].value], "", true) != 0 { return 5; }
            draft.push(Expired { r.key + 1, r.value, deadline, r.revision });
        }
        if ttl_log::add_op(ops, log[r.key..r.value], "", true) != 0 { return 5; } used += 1;
    }
    if used == 0 { return 9; }
    let status = ttl_log::commit_batch(log, expected, revision, ops); if status != 0 { return status; }
    out.clear(); for item in draft { out.push(item); } return 0;
}
