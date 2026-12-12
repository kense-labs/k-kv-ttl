import std;
import kv_ttl from "..";
import os;
fn fixture() -> u8[>..] {
    let path = str("kv-", random_seed()); var log = str(""); var ops = str("");
    assert(ttl_log::add_op(ops, "ns/b", "old", false) == 0);
    assert(ttl_log::add_op(ops, "ns/a", "", false) == 0);
    assert(ttl_log::add_op(ops, "ns2/x", "other", false) == 0);
    assert(ttl_log::commit_file(path, log, 0, 2, ops) == 0);
    let before = str(log); ops.clear();
    assert(ttl_log::add_op(ops, "ns/b", "new", false) == 0);
    assert(ttl_log::add_op(ops, "ns/a", "", true) == 0);
    let valid = str(ops); assert(ttl_log::add_op(ops, "ns/a", "again", false) == 0);
    assert(ttl_log::commit_file(path, log, 2, 5, ops) == 6 && log[..] == before[..]);
    var disk = str(""); assert(read_file(path, disk) && disk[..] == before[..]);
    assert(ttl_log::commit_file(path, log, 2, 5, valid) == 0);
    var rows: ttl_log::Row[>..] = []; assert(ttl_log::range_at(log, 2, "ns/", "ns0", rows) == 0 && rows.len == 2);
    assert(log[rows[0].key..rows[0].value] == "ns/a" && rows[0].end == rows[0].value && log[rows[1].value..rows[1].end] == "old");
    assert(ttl_log::range_at(log, 5, "ns/", "ns0", rows) == 0 && rows.len == 1 && log[rows[0].value..rows[0].end] == "new");
    assert(ttl_log::range_at(log, 5, "z", "", rows) == 0 && rows.len == 0);
    assert(write_file(path, log[..log.len - 1])); disk.clear(); assert(read_file(path, disk) && delete_file(path));
    var state = ttl_log::Recovery { .. }; assert(ttl_log::replay(disk, rows, state) == 0 && state.torn && state.latest == 2 && rows.len == 3 && state.valid == before.len);
    assert(ttl_log::commit_batch(disk, 2, 5, valid) == 4);
    var recovered = str(disk[..state.valid]); assert(ttl_log::commit_batch(recovered, 2, 5, valid) == 0 && recovered[..] == log[..]); return recovered;
}
fn main() {
    var log = fixture(); var expired: kv_ttl::Expired[>..] = []; var rows: ttl_log::Row[>..] = [];
    assert(kv_ttl::put(log, 5, 6, "b", "", 50) == 0 && kv_ttl::put(log, 6, 7, "a", "z", 50) == 0);
    let path = str("ttl-", random_seed()); assert(write_file_atomic(path, log)); log.clear(); assert(read_file(path, log) && delete_file(path));
    assert(kv_ttl::expire_at(log, 7, 8, 49, 1, expired) == 9);
    assert(kv_ttl::expire_at(log, 7, 8, 50, 1, expired) == 0 && expired.len == 1 && log[expired[0].key..expired[0].end] == "a");
    assert(kv_ttl::expire_at(log, 8, 9, 50, 1, expired) == 0 && expired.len == 1 && log[expired[0].key..expired[0].end] == "b");
    assert(kv_ttl::put(log, 9, 10, "a", "old", 60) == 0);
    var ops = str(""); assert(ttl_log::add_op(ops, "\x01a", "new", false) == 0 && ttl_log::commit_batch(log, 10, 11, ops) == 0);
    assert(kv_ttl::expire_at(log, 11, 12, 70, 2, expired) == 0 && expired.len == 0);
    assert(ttl_log::range_at(log, 12, "\x01", "\x03", rows) == 0 && rows.len == 1 && log[rows[0].value..rows[0].end] == "new");
    assert(kv_ttl::put(log, 12, 13, "a", "again", 80) == 0);
    ops.clear(); assert(ttl_log::add_op(ops, "\x02z", "?", false) == 0 && ttl_log::commit_batch(log, 13, 14, ops) == 0);
    let saved = str(log); assert(kv_ttl::expire_at(log, 14, 15, 90, 2, expired) == 8 && log[..] == saved[..]);
    assert(kv_ttl::ttl_diagnostic(8) == "invalid expiry record"); print("E2E OK");
}
