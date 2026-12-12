# k-inference-onnx

K1721 · 模型执行后端 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

直接解析 4 MiB 以内 ONNX Protobuf，opset 13、单个静态 [1,N] float32 输入输出，宽度 1–256。支持顺序 MatMul、向量 Add、Relu，权重用 raw_data，未实现属性、分支或外部权重。每消息最多 64 字段。记录解析到结果的用时和两个固定激活缓冲的峰值 2048 字节，不含模型、解析栈及进程开销。

## 使用与验证

在消费项目运行 `k add kense-labs/k-inference-onnx` 和 `k lock`，然后在源码中使用 `import inference_onnx;`。

[实现](inference_onnx.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

ONNX 1.17.0 生成并检查的三节点模型及 Tanh 变体，两个输入各 -2–2，工作区 2047 或 2048 字节，闭式核对输出、失败状态和不支持节点名。端到端另对照 ReferenceEvaluator 的 [0,17]，重复运行、全部截断前缀及错误形状。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
