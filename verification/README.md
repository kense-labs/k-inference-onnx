# 有限域契约验证

- 实现提交 `34d76dfdb882d351b40583d7b031c7a9f90656a0`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为直接解析 4 MiB 以内 ONNX Protobuf，opset 13、单个静态 [1,N] float32 输入输出，宽度 1–256。支持顺序 MatMul、向量 Add、Relu，权重用 raw_data，未实现属性、分支或外部权重。每消息最多 64 字段。记录解析到结果的用时和两个固定激活缓冲的峰值 2048 字节，不含模型、解析栈及进程开销。
- [独立判据及枚举](model.k) 生成 100 个观察值，期望为真的有 25 个，为假的有 75 个。
- 输入边界为ONNX 1.17.0 生成并检查的三节点模型及 Tanh 变体，两个输入各 -2–2，工作区 2047 或 2048 字节，闭式核对输出、失败状态和不支持节点名。端到端另对照 ReferenceEvaluator 的 [0,17]，重复运行、全部截断前缀及错误形状。
- 契约文件 SHA-256 为 `cfa665d1b1d046f6dac2d01de5c7aac104ed27920a8639d0c7580ec30fd44f01`。

## 结果

```text
states: 199 generated, 100 distinct, 0 left on queue, depth 2
actions (times enabled): Done=99 Evaluate=99
VERDICT: PASS
states: 201 generated, 101 distinct, 0 left on queue, depth 2
actions (times enabled): Done=100 Evaluate=100
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `limit < 2048` 改为 `limit <= 2048` 后，第 2 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
