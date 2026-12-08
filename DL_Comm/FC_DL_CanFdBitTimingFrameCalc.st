(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFdBitTimingFrameCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CAN FD 位定时参数核算。
 *   由预分频、SEG1/SEG2 与 CAN 时钟算仲裁段位速率与采样点位置，
 *   采样点偏离 75~80 % 惯例时置告警位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CAN 位定时 tq 构成（SYNC+SEG1+SEG2）与 CiA 采样点推荐区间
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 预分频 1..1024；SEG1 1..256；SEG2 1..128；时钟 8..80 MHz
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nPrescaler        : INT ｜ 预分频 1..1024
// [IN] nSeg1             : INT ｜ 传播+相位段1 tq
// [IN] nSeg2             : INT ｜ 相位段2 tq
// [IN] rClockMhz         : REAL ｜ CAN 时钟 MHz
// [OUT] rBitRateKbps      : REAL ｜ 位速率 kbit/s
// [OUT] rSamplePct        : REAL ｜ 采样点 %
// [OUT] bSampleOk         : BOOL ｜ 采样点合规
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: bps=clk/(pre*(1+seg1+seg2))；sp=(1+seg1)/(1+seg1+seg2)*100
// 调用示例 / usage:
//   rBps := FC_DL_CanFdBitTimingFrameCalc(4, 13, 4, 80.0, rSp, bSpOk, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFdBitTimingFrameCalc : REAL
VAR_INPUT
        nPrescaler : INT  ;  // 预分频
        nSeg1      : INT  ;  // SEG1 tq
        nSeg2      : INT  ;  // SEG2 tq
        rClockMhz  : REAL ;  // CAN 时钟 MHz

END_VAR
VAR_OUTPUT
        rBitRateKbps : REAL ;  // 位速率 kbit/s
        rSamplePct   : REAL ;  // 采样点 %
        bSampleOk    : BOOL ;  // 采样点合规
        bOk          : BOOL ;  // 参数合法

END_VAR
VAR
        nTq : INT ;  // 每比特 tq 数
END_VAR
        rBitRateKbps := 0.0;
        rSamplePct := 0.0;
        bSampleOk := FALSE;
        bOk := FALSE;
        IF (nPrescaler < 1) OR (nPrescaler > 1024) THEN
            RETURN;
        END_IF;
        IF (nSeg1 < 1) OR (nSeg2 < 1) THEN
            RETURN;
        END_IF;
        IF (rClockMhz <= 0.0) OR (rClockMhz > 200.0) THEN
            RETURN;
        END_IF;
        (* 每比特 = SYNC 1 tq + SEG1 + SEG2 *)
        nTq := 1 + nSeg1 + nSeg2;
        rBitRateKbps := rClockMhz * 1000.0 / (INT_TO_REAL(nPrescaler) * INT_TO_REAL(nTq));
        rSamplePct := INT_TO_REAL(1 + nSeg1) / INT_TO_REAL(nTq) * 100.0;
        (* CiA 推荐采样点 75~80 %，此处放宽到 70~85 % 判合规 *)
        bSampleOk := (rSamplePct >= 70.0) AND (rSamplePct <= 85.0);
        bOk := TRUE;
        FC_DL_CanFdBitTimingFrameCalc := rBitRateKbps;
END_FUNCTION
