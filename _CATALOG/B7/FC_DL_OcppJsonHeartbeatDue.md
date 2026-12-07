# FC_DL_OcppJsonHeartbeatDue

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 OCPP 1.6J 第 5.11 节 Heartbeat 与 5.6 节配置项 HeartbeatInterval

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNowS` | `REAL` | — | 当前单调秒 |
| `rLastBeatS` | `REAL` | — | 上次心跳秒 |
| `nIntervalS` | `INT` | — | 间隔 [s] |
| `nJitterPct` | `INT` | — | 抖动 [%] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNextS` | `REAL` | — | 下次到期秒（HMI 显示） |
| `rElapsedS` | `REAL` | — | 已过时长 |

## 调用示例

```iecst
// 输出需声明同名变量：rNextS_o : REAL, rElapsedS_o : REAL
r := FC_DL_OcppJsonHeartbeatDue(rNowS := 1.0, rLastBeatS := 1.0, nIntervalS := 1, nJitterPct := 1, rNextS => rNextS_o, rElapsedS => rElapsedS_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rNowS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLastBeatS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nIntervalS` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nJitterPct` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
