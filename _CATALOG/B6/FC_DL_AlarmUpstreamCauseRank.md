# FC_DL_AlarmUpstreamCauseRank

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 62682-2014 第 9 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aHop` | `ARRAY[0..7] OF INT` | — |  |
| `aFanout` | `ARRAY[0..7] OF INT` | — |  |
| `aFirst` | `ARRAY[0..7] OF BOOL` | — |  |
| `nCount` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nTop` | `INT` | — |  |
| `rTopScore` | `REAL` | — |  |
| `nSecond` | `INT` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nTop_o : INT, rTopScore_o : REAL, nSecond_o : INT, bValid_o : BOOL
r := FC_DL_AlarmUpstreamCauseRank(aHop := [1, 1, 1, 1, 1, 1, 1, 1], aFanout := [1, 1, 1, 1, 1, 1, 1, 1], aFirst := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], nCount := 1, nTop => nTop_o, rTopScore => rTopScore_o, nSecond => nSecond_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aHop` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aFanout` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aFirst` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
