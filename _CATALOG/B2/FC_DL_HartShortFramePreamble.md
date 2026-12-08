# FC_DL_HartShortFramePreamble

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 HART 通信协议（HCF_SPEC-13）物理层与数据链路层短帧/长帧定界符定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `byDelim` | `BYTE` | — | 定界符 |
| `nPreamble` | `INT` | — | 前导个数 |
| `nPollAddr` | `INT` | — | 短帧轮询地址 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bPreOk` | `BOOL` | — | 前导合法 |
| `nFrameType` | `INT` | — | 帧类别 |
| `bBurst` | `BOOL` | — | 突发 |
| `nAddrOut` | `INT` | — | 有效地址 |

## 调用示例

```iecst
// 输出需声明同名变量：bPreOk_o : BOOL, nFrameType_o : INT, bBurst_o : BOOL, nAddrOut_o : INT
r := FC_DL_HartShortFramePreamble(byDelim := 16#01, nPreamble := 1, nPollAddr := 1, bPreOk => bPreOk_o, nFrameType => nFrameType_o, bBurst => bBurst_o, nAddrOut => nAddrOut_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `byDelim` 边界 | 16#00 / 16#7F / 16#FF | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPreamble` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPollAddr` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
