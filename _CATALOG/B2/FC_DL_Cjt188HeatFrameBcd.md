# FC_DL_Cjt188HeatFrameBcd

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 累计热量数据格式（5 字节 BCD）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byB0` | `BYTE` | — | BCD 高字节 |
| `byB1` | `BYTE` | — |  |
| `byB2` | `BYTE` | — |  |
| `byB3` | `BYTE` | — |  |
| `byB4` | `BYTE` | — | BCD 低字节 |
| `rScale` | `REAL` | — | 刻度 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rValue` | `REAL` | — | 实值 |
| `bBcdValid` | `BOOL` | — | BCD 合法 |
| `bOverflow` | `BOOL` | — | 超精度 |

## 调用示例

```iecst
// 输出需声明同名变量：rValue_o : REAL, bBcdValid_o : BOOL, bOverflow_o : BOOL
r := FC_DL_Cjt188HeatFrameBcd(byB0 := 16#01, byB1 := 16#01, byB2 := 16#01, byB3 := 16#01, byB4 := 16#01, rScale := 1.0, rValue => rValue_o, bBcdValid => bBcdValid_o, bOverflow => bOverflow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byB0` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byB1` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byB2` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byB3` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
