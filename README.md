# k-inference-onnx

K1721 · 模型执行后端 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

直接解析 4 MiB 以内 ONNX Protobuf，opset 13、单个静态 [1,N] float32 输入输出，宽度 1–256。支持顺序 MatMul、向量 Add、Relu，权重用 raw_data，未实现属性、分支或外部权重。每消息最多 64 字段。记录解析到结果的用时和两个固定激活缓冲的峰值 2048 字节，不含模型、解析栈及进程开销。

## 架构与安装

根门面 [`inference_onnx.k`](inference_onnx.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import inference_onnx;`：

```sh
k add kense-labs/k-inference-onnx --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](inference_onnx.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：ONNX 1.17.0 生成并检查的三节点模型及 Tanh 变体，两个输入各 -2–2，工作区 2047 或 2048 字节，闭式核对输出、失败状态和不支持节点名。端到端另对照 ReferenceEvaluator 的 [0,17]，重复运行、全部截断前缀及错误形状。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
