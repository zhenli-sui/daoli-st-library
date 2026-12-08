# FC_DL_HartUnitCodeFrameMap

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 HART 通用命令 0 单位码表（HCF_SPEC-127 单位枚举，常用区间）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byUnit` | `BYTE` | — | 单位码 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nDimCode` | `INT` | — | 量纲类 |
| `rToSi` | `REAL` | — | 换算系数 |
| `bTempAbs` | `BOOL` | — | 绝对温度 |
| `bKnown` | `BOOL` | — | 命中 |

## 调用示例

```iecst
// 输出需声明同名变量：nDimCode_o : INT, rToSi_o : REAL, bTempAbs_o : BOOL, bKnown_o : BOOL
r := FC_DL_HartUnitCodeFrameMap(byUnit := 16#01, nDimCode => nDimCode_o, rToSi => rToSi_o, bTempAbs => bTempAbs_o, bKnown => bKnown_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byUnit` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
