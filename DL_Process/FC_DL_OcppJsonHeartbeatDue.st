(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OcppJsonHeartbeatDue
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   OCPP 心跳到期判定：按协商的 interval 与上次心跳时刻算是否该发。
 *   桩侧用固定定时器而不是协商值，后台改 interval 后桩不回，判"离线"；这是联调高频坑。
 * 溯源 (Origin)         : 道莅自研 · 依据 OCPP 1.6J 第 5.11 节 Heartbeat 与 5.6 节配置项 HeartbeatInterval
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 时间 s；采用单调递增的秒计数（避免墙钟跳变）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rNowS        单调秒计数
//   rLastBeatS   上次心跳时刻
//   nIntervalS   协商的心跳间隔 [s]（后台下发）
//   nJitterPct   抖动百分比（防多桩同时打后台）
// 计算口径 / formula:
//   elapsed = now - last
//   due_thr = interval × (1 - jitter/100)
//   到期 = elapsed >= due_thr；interval<=0 视为禁用
// 调用示例 / usage:
//   bDue := FC_DL_OcppJsonHeartbeatDue(rNowS := 1830.0, rLastBeatS := 1770.0,
//           nIntervalS := 60, nJitterPct := 5, rNextS => rNext);
// 扫描周期 / 每 1 s
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OcppJsonHeartbeatDue : BOOL
VAR_INPUT
    rNowS       : REAL;  // 当前单调秒
    rLastBeatS  : REAL;  // 上次心跳秒
    nIntervalS  : INT;   // 间隔 [s]
    nJitterPct  : INT;   // 抖动 [%]
END_VAR
VAR_OUTPUT
    rNextS      : REAL;  // 下次到期秒（HMI 显示）
    rElapsedS   : REAL;  // 已过时长
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_ZERO : REAL := 0.0;
END_VAR
VAR
    rThr : REAL;
END_VAR

// 段 1｜预置
rNextS := 0.0;
rElapsedS := 0.0;
rThr := 0.0;

// 段 2｜已过时长与阈值
IF nIntervalS > 0 THEN
    rElapsedS := rNowS - rLastBeatS;
    rThr := DINT_TO_REAL(nIntervalS);
    IF nJitterPct > 0 THEN
        rThr := rThr * (1.0 - DINT_TO_REAL(nJitterPct) / DL_100);
    END_IF;
    rNextS := rLastBeatS + rThr;
END_IF;

FC_DL_OcppJsonHeartbeatDue := (nIntervalS > 0) AND (rElapsedS >= rThr);
END_FUNCTION
