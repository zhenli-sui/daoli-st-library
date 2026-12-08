# FC_DL_DpDataExchangeFrameSplit

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 PI PROFIBUS DP 规范 数据交换帧（FC 字节数据长度位与输入/输出数据域划分）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byFc` | `BYTE` | — | 功能码 |
| `nDataBytes` | `INT` | — | 数据域总字节 |
| `nCfgInLen` | `INT` | — | 组态输入字节 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nFcLen` | `INT` | — | 声明长度 |
| `bLenAgree` | `BOOL` | — | 长度自洽 |
| `nInLen` | `INT` | — | 输入长度 |
| `nOutLen` | `INT` | — | 输出长度 |
| `bConsistent` | `BOOL` | — | 与组态一致 |

## 调用示例

```iecst
// 输出需声明同名变量：nFcLen_o : INT, bLenAgree_o : BOOL, nInLen_o : INT, nOutLen_o : INT, bConsistent_o : BOOL
r := FC_DL_DpDataExchangeFrameSplit(byFc := 16#01, nDataBytes := 1, nCfgInLen := 1, nFcLen => nFcLen_o, bLenAgree => bLenAgree_o, nInLen => nInLen_o, nOutLen => nOutLen_o, bConsistent => bConsistent_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byFc` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nDataBytes` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCfgInLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
