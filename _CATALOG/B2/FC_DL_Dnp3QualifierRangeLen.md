# FC_DL_Dnp3QualifierRangeLen

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.1.2 节 表 4-1（对象限定词码与范围字段）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nQual` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nRangeBytes` | `INT` | — | 未列出的码：保持零值并报 bKnown=FALSE，由上层记帧错误 |
| `nPrefixBytes` | `INT` | — |  |
| `bStartStop` | `BOOL` | — | 起止式（范围由 start/stop 界定） |
| `bAllObjects` | `BOOL` | — | 0x06 全部对象，无范围字段 |
| `bKnown` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nRangeBytes_o : INT, nPrefixBytes_o : INT, bStartStop_o : BOOL, bAllObjects_o : BOOL, bKnown_o : BOOL
r := FC_DL_Dnp3QualifierRangeLen(nQual := 1, nRangeBytes => nRangeBytes_o, nPrefixBytes => nPrefixBytes_o, bStartStop => bStartStop_o, bAllObjects => bAllObjects_o, bKnown => bKnown_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nQual` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
