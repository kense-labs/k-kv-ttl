# 有限域契约验证

- 实现提交 `66abf39adf050f5aeabbc3ea4c776490837a16de`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为KB01 日志中 0x01 和 0x02 前缀分别保留给值和绝对到期时间，零表示永久。使用调用方提供的非负统一时钟，按键序逐批处理最多 128 个到期索引。只在值修订与索引相同时同步删除值，过时索引单独清理。未触发清理前过期值仍可见，不含后台计时器、租约续约、时钟同步或远程服务。
- [独立判据及枚举](model.k) 生成 480 个观察值，期望为真的有 98 个，为假的有 382 个。
- 输入边界为两个键各四种有效期、五个时刻、三个容量和两种预期修订。核对临界到期、空值、分批删除、输出与失败隔离。另测截断恢复、过期索引与新值冲突及后续畸形记录导致整个清理失败。未穷尽时钟回拨、并发和异常掉电。
- 契约文件 SHA-256 为 `9380bb28984bb43e49fbbd83085f02ca41499db698a4046b7195e019deec1a14`。

## 结果

```text
states: 959 generated, 480 distinct, 0 left on queue, depth 2
actions (times enabled): Done=479 Evaluate=479
VERDICT: PASS
states: 961 generated, 481 distinct, 0 left on queue, depth 2
actions (times enabled): Done=480 Evaluate=480
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `deadline > now` 改为 `deadline >= now` 后，第 39 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
