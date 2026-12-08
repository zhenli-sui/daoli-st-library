(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpTokenFrameTiming
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   PROFIBUS DP 令牌轮转时间估算：位时间 = 1/波特率，帧传输时间 = 帧字节 ×
 *   11 位（含起始/停止/校验）× 位时间，令牌循环 = 站数 × (帧时间 + Tsdr)。
 *   用它校核"组态里的看门狗时间是否够用"——不够就是随机掉站，很难现场复现。

 * 溯源 (Origin)         : 道莅自研 · 依据 PI PROFIBUS DP 规范 令牌轮转与槽时间（Tslot/Tsdr/Ttr）定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 波特率 kbit/s、站数、最大帧字节、每站从站处理时间 ms
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBaudKbit  : INT                    ｜ 波特率 [kbit/s]
// [IN  ] nStations  : INT                    ｜ 令牌环内主站数
// [IN  ] nFrameBytes: INT                    ｜ 单帧最大字节数（含协议头）
// [IN  ] rTsdrMs    : REAL                   ｜ 站响应时间 Tsdr [ms]
// [IN  ] rProcMs    : REAL                   ｜ 每站协议处理时间 [ms]
// [IN  ] rWatchdogMs: REAL                   ｜ 组态看门狗时间 [ms]
// [OUT ] rBitTimeUs : REAL                   ｜ 位时间 [us]
// [OUT ] rTtrMs     : REAL                   ｜ 令牌循环时间 [ms]
// [OUT ] bWdgFit    : BOOL                   ｜ TRUE = 看门狗 > 令牌循环 × 2
// 计算口径 / formula:
//   位时间 us = 1000 / nBaudKbit
//   帧时间 ms = nFrameBytes × 11 × 位时间 / 1000
//   令牌循环 = nStations × (帧时间 + Tsdr + 处理)
// 调用示例 / usage:
//   rT := FC_DL_DpTokenFrameTiming(nBaudKbit := 1500, nStations := 3, nFrameBytes := 64,
//           rTsdrMs := 0.1, rProcMs := 0.5, rWatchdogMs := 20.0,
//           rBitTimeUs => rB, rTtrMs => rT, bWdgFit => bF);
//     // 位时间 0.67 us，帧 0.47 ms，令牌循环约 3.2 ms，看门狗够用
// 扫描周期 / scan: 组态时一次；在线可每 10 s 复算
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpTokenFrameTiming : INT
VAR_INPUT
    nBaudKbit  : INT;    // 波特率 [kbit/s]
    nStations  : INT;    // 主站数
    nFrameBytes: INT;    // 帧字节数
    rTsdrMs    : REAL;   // Tsdr [ms]
    rProcMs    : REAL;   // 处理时间 [ms]
    rWatchdogMs: REAL;   // 看门狗 [ms]
END_VAR
VAR_OUTPUT
    rBitTimeUs : REAL;   // 位时间 [us]
    rTtrMs     : REAL;   // 令牌循环 [ms]
    bWdgFit    : BOOL;   // 看门狗够用
END_VAR
VAR CONSTANT
    DL_BITS : REAL := 11.0;
    DL_US   : REAL := 1000.0;
    DL_MS   : REAL := 1000.0;
    DL_K2   : REAL := 2.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rBitUs  : REAL;
    rFrameMs: REAL;
    rPerSta : REAL;
END_VAR

rBitTimeUs := 0.0;
rTtrMs := 0.0;
bWdgFit := FALSE;

IF nBaudKbit > 0 AND nStations > 0 THEN
    // 段 1｜位时间
    rBitUs := DL_US / INT_TO_REAL(nBaudKbit);
    rBitTimeUs := rBitUs;
    // 段 2｜帧时间（11 bit/字节）
    rFrameMs := INT_TO_REAL(nFrameBytes) * DL_BITS * rBitUs / DL_MS;
    // 段 3｜令牌循环
    rPerSta := rFrameMs + rTsdrMs + rProcMs;
    rTtrMs := INT_TO_REAL(nStations) * rPerSta;
    // 段 4｜看门狗余量
    IF rWatchdogMs > rTtrMs * DL_K2 THEN
        bWdgFit := TRUE;
    END_IF;
END_IF;
FC_DL_DpTokenFrameTiming := REAL_TO_INT(rTtrMs * 1000.0);

END_FUNCTION
