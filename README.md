# k-kv-ttl

K0634 · 到期索引 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

KB01 日志中 0x01 和 0x02 前缀分别保留给值和绝对到期时间，零表示永久。使用调用方提供的非负统一时钟，按键序逐批处理最多 128 个到期索引。只在值修订与索引相同时同步删除值，过时索引单独清理。未触发清理前过期值仍可见，不含后台计时器、租约续约、时钟同步或远程服务。

## 使用与验证

在消费项目运行 `k add kense-labs/k-kv-ttl` 和 `k lock`，然后在源码中使用 `import kv_ttl;`。

[实现](kv_ttl.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

两个键各四种有效期、五个时刻、三个容量和两种预期修订。核对临界到期、空值、分批删除、输出与失败隔离。另测截断恢复、过期索引与新值冲突及后续畸形记录导致整个清理失败。未穷尽时钟回拨、并发和异常掉电。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
