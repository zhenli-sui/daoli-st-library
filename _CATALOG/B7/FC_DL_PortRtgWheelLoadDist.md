# FC_DL_PortRtgWheelLoadDist

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <轮胎式集装箱门式起重机> 第 6 节轮压计算 与 <工程机械轮胎使用规范>

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLoadT` | `REAL` | — | 吊载 [t] |
| `rTrolleyPosM` | `REAL` | — | 小车位置 [m] |
| `rSpanM` | `REAL` | — | 跨距 [m] |
| `rSelfWTot` | `REAL` | — | 自重 [t] |
| `rSelfWSea` | `REAL` | — | 自重海侧分配比 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMaxWheelT` | `REAL` | — | 最大单轮轮压 [t] |
| `rDiffPctOut` | `REAL` | — | 轮压差异率 [%] |
| `bOverDiff` | `BOOL` | — | TRUE = 差异 >15% |

## 调用示例

```iecst
// 输出需声明同名变量：rMaxWheelT_o : REAL, rDiffPctOut_o : REAL, bOverDiff_o : BOOL
r := FC_DL_PortRtgWheelLoadDist(rLoadT := 1.0, rTrolleyPosM := 1.0, rSpanM := 1.0, rSelfWTot := 1.0, rSelfWSea := 1.0, rMaxWheelT => rMaxWheelT_o, rDiffPctOut => rDiffPctOut_o, bOverDiff => bOverDiff_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLoadT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTrolleyPosM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSpanM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSelfWTot` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
