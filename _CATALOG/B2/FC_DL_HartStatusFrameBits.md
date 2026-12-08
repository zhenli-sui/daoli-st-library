# FC_DL_HartStatusFrameBits

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 HART 应答状态字节定义（HCF_SPEC-13 响应码字段）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byStat0` | `BYTE` | — | 状态字节 0 |
| `byStat1` | `BYTE` | — | 状态字节 1 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bPvSaturated` | `BOOL` | — | 超量程 |
| `bCurSat` | `BOOL` | — | 电流饱和 |
| `bFixedCur` | `BOOL` | — | 固定电流 |
| `bCommErr` | `BOOL` | — | 通信错误 |
| `bCmdErr` | `BOOL` | — | 命令错误 |
| `bDevMal` | `BOOL` | — | 设备故障 |
| `bUsable` | `BOOL` | — | 帧可用 |

## 调用示例

```iecst
// 输出需声明同名变量：bPvSaturated_o : BOOL, bCurSat_o : BOOL, bFixedCur_o : BOOL, bCommErr_o : BOOL, bCmdErr_o : BOOL, bDevMal_o : BOOL, bUsable_o : BOOL
r := FC_DL_HartStatusFrameBits(byStat0 := 16#01, byStat1 := 16#01, bPvSaturated => bPvSaturated_o, bCurSat => bCurSat_o, bFixedCur => bFixedCur_o, bCommErr => bCommErr_o, bCmdErr => bCmdErr_o, bDevMal => bDevMal_o, bUsable => bUsable_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byStat0` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byStat1` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
