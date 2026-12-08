# FC_DL_Cjt188FrameLenCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 帧格式（L 字节与整帧长度关系）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byL` | `BYTE` | — | L 字节 |
| `nRxLen` | `INT` | — | 实收长度 |
| `byEndByte` | `BYTE` | — | 结束符 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nExpectLen` | `INT` | — | 期望长度 |
| `nDelta` | `INT` | — | 偏差 |
| `bLenOk` | `BOOL` | — | 长度合格 |
| `bEndOk` | `BOOL` | — | 结束符合格 |

## 调用示例

```iecst
// 输出需声明同名变量：nExpectLen_o : INT, nDelta_o : INT, bLenOk_o : BOOL, bEndOk_o : BOOL
r := FC_DL_Cjt188FrameLenCheck(byL := 16#01, nRxLen := 1, byEndByte := 16#01, nExpectLen => nExpectLen_o, nDelta => nDelta_o, bLenOk => bLenOk_o, bEndOk => bEndOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byL` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nRxLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `byEndByte` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
