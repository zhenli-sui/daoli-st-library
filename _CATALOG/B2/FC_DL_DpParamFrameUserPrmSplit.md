# FC_DL_DpParamFrameUserPrmSplit

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 PI PROFIBUS DP 规范 Set_Prm 用户参数域（WD_Fact/Min_Tsdr/Ident_Number）定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byP0` | `BYTE` | — | 用户参数 0 |
| `byP1` | `BYTE` | — | 用户参数 1 |
| `byP2` | `BYTE` | — | 用户参数 2 |
| `byP3` | `BYTE` | — | 用户参数 3 |
| `byP4` | `BYTE` | — | 用户参数 4 |
| `byP5` | `BYTE` | — | 用户参数 5 |
| `byP6` | `BYTE` | — | 用户参数 6 |
| `byP7` | `BYTE` | — | 用户参数 7 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nWdgFact1` | `INT` | — | 看门狗因子 1 |
| `nWdgFact2` | `INT` | — | 看门狗因子 2 |
| `nMinTsdr` | `INT` | — | 最小 Tsdr |
| `nIdentNo` | `DINT` | — | Ident 号 |
| `nGroupId` | `INT` | — | 组标识 |
| `bWdgValid` | `BOOL` | — | 因子有效 |

## 调用示例

```iecst
// 输出需声明同名变量：nWdgFact1_o : INT, nWdgFact2_o : INT, nMinTsdr_o : INT, nIdentNo_o : DINT, nGroupId_o : INT, bWdgValid_o : BOOL
r := FC_DL_DpParamFrameUserPrmSplit(byP0 := 16#01, byP1 := 16#01, byP2 := 16#01, byP3 := 16#01, byP4 := 16#01, byP5 := 16#01, byP6 := 16#01, byP7 := 16#01, nWdgFact1 => nWdgFact1_o, nWdgFact2 => nWdgFact2_o, nMinTsdr => nMinTsdr_o, nIdentNo => nIdentNo_o, nGroupId => nGroupId_o, bWdgValid => bWdgValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byP0` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byP1` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byP2` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byP3` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
