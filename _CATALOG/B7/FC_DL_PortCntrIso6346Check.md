# FC_DL_PortCntrIso6346Check

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ISO 6346 集装箱识别标记 第 6 节校验位算法 与 GB/T 1836

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `anOwnerCode` | `ARRAY[1..4] OF INT` | — | 所有者字母 ASCII，0 表示不足 4 位 |
| `anSerial` | `ARRAY[1..6] OF INT` | — | 序号 0~9 |
| `nCheck` | `INT` | — | 报文校验位 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nCalc` | `INT` | — | 计算出的校验位 |
| `bCharBad` | `BOOL` | — | TRUE = 出现非字母/非数字字符 |

## 调用示例

```iecst
// 输出需声明同名变量：nCalc_o : INT, bCharBad_o : BOOL
r := FC_DL_PortCntrIso6346Check(anOwnerCode := [1, 1, 1, 1], anSerial := [1, 1, 1, 1, 1, 1], nCheck := 1, nCalc => nCalc_o, bCharBad => bCharBad_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `anOwnerCode` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `anSerial` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCheck` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
