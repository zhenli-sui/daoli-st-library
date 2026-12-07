# FC_DL_UdsFrameSidClassify

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSidRaw` | `INT` | — | 原始 SID 0~255 / Raw service identifier |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSidBase` | `INT` | — | 服务基号 0~127 / Base service id |
| `iServiceClass` | `INT` | — | 类别 1会话 2读 3写 4例程 5安全 6DTC 7保活 8复位 9传输 10否定 / Service class |
| `bSuppressRsp` | `BOOL` | — | 抑制正响应位 / Suppress positive response |
| `bKnown` | `BOOL` | — | 已定义服务 / Defined service |

## 调用示例

```iecst
// 输出需声明同名变量：nSidBase_o : INT, iServiceClass_o : INT, bSuppressRsp_o : BOOL, bKnown_o : BOOL
r := FC_DL_UdsFrameSidClassify(nSidRaw := 1, nSidBase => nSidBase_o, iServiceClass => iServiceClass_o, bSuppressRsp => bSuppressRsp_o, bKnown => bKnown_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nSidRaw` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
