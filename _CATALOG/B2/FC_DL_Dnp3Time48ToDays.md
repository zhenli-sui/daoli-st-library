# FC_DL_Dnp3Time48ToDays

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.6 节（时间戳格式与字节序）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aBuf` | `ARRAY[1..6] OF BYTE` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nDay` | `DINT` | — |  |
| `nMsOfDay` | `DINT` | — |  |
| `nHour` | `INT` | — | 段 3｜当日时分秒（便于直接显示与 SOE 排序核对） |
| `nMin` | `INT` | — |  |
| `nSec` | `INT` | — |  |
| `bNotSet` | `BOOL` | — | 48 位全 0 = 未同步 |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nDay_o : DINT, nMsOfDay_o : DINT, nHour_o : INT, nMin_o : INT, nSec_o : INT, bNotSet_o : BOOL, bOk_o : BOOL
r := FC_DL_Dnp3Time48ToDays(aBuf := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nDay => nDay_o, nMsOfDay => nMsOfDay_o, nHour => nHour_o, nMin => nMin_o, nSec => nSec_o, bNotSet => bNotSet_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aBuf` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
