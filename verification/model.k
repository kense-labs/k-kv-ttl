import std;
import kv_ttl from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for a in 4 { for b in 4 { for time in 5 { for limit in 3 { for match_rev in 2 {
        var log = str(""); assert(kv_ttl::put(log, 0, 1, "b", "v", b) == 0 && kv_ttl::put(log, 1, 2, "a", "", a) == 0);
        let saved = str(log); var out: kv_ttl::Expired[>..] = [kv_ttl::Expired { 0, 0, 0, 99 }];
        let rc = kv_ttl::expire_at(log, 1 + match_rev, 3, time, limit, out);
        let first = a > 0 && a <= time; let second = b > 0 && b <= time && (!first || limit == 2);
        let count = (if first { 1 } else { 0 }) + (if second { 1 } else { 0 });
        let code = if limit == 0 { 1 } else if match_rev == 0 { 3 } else if count == 0 { 9 } else { 0 };
        var post = out.len == 1 && out[0].previous == 99 && log[..] == saved[..];
        if code == 0 {
            var rows: ttl_log::Row[>..] = [];
            post = ttl_log::range_at(log, 3, "\x01", "\x02", rows) == 0 && rows.len == 2 - count && out.len == count;
            if first { post = post && out[0].previous == 2 && out[0].deadline == a && log[out[0].key..out[0].end] == "a"; }
            if second { post = post && out[count - 1].previous == 1 && out[count - 1].deadline == b && log[out[count - 1].key..out[count - 1].end] == "b"; }
        }
        law(k, code == 0, rc == 0, rc == code && post); k += 1;
    } } } } }
}
