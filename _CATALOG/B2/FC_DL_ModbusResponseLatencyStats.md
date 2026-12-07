# FC_DL_ModbusResponseLatencyStats

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Modbus 串行链路规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nLatMs` | `INT` | — |  |
| `bTimeout` | `BOOL` | — |  |
| `bSample` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |
| `nBudgetMs` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSamples` | `INT` | — | 段 3｜输出 |
| `nAvgMs` | `INT` | — |  |
| `nMaxMs` | `INT` | — |  |
| `nTimeoutPermille` | `INT` | — |  |
| `nP95Ms` | `INT` | — |  |
| `bQualityOk` | `BOOL` | — | 段 5｜合格判定：均值不超预算且超时率 < 1%（千分比 < 10） |

## 调用示例

```iecst
// 输出需声明同名变量：nSamples_o : INT, nAvgMs_o : INT, nMaxMs_o : INT, nTimeoutPermille_o : INT, nP95Ms_o : INT, bQualityOk_o : BOOL
r := FC_DL_ModbusResponseLatencyStats(nLatMs := 1, bTimeout := TRUE, bSample := TRUE, bReset := TRUE, nBudgetMs := 1, nSamples => nSamples_o, nAvgMs => nAvgMs_o, nMaxMs => nMaxMs_o, nTimeoutPermille => nTimeoutPermille_o, nP95Ms => nP95Ms_o, bQualityOk => bQualityOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nLatMs` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bTimeout` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSample` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
