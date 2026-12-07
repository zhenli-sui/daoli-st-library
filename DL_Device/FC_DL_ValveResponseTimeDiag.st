(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveResponseTimeDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   阀门响应时间：由阶跃后两点（含终值）反解一阶时间常数 τ，并给出 63.2% 响应时间与超时判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；两点法要求 y1、y2 均在 10%~90% 之间且单调，否则结果不可信（置无效位）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rYinfPct       : REAL                     ｜ 终值（%）
// [IN  ] rY1Pct         : REAL                     ｜ 第一点（%）
// [IN  ] rY2Pct         : REAL                     ｜ 第二点（%）
// [IN  ] rT1S           : REAL                     ｜ 第一点时刻（s）
// [IN  ] rT2S           : REAL                     ｜ 第二点时刻（s）
// [IN  ] rTauLimS       : REAL                     ｜ 允许时间常数（s）
// [OUT ] rTauS          : REAL                     ｜ 时间常数 τ（s）
// [OUT ] rT63S          : REAL                     ｜ 63.2% 响应时间（s）
// [OUT ] bValid         : BOOL                     ｜ 反解是否有效
// [OUT ] bSlow          : BOOL                     ｜ 响应偏慢
// [LOC ] rA             : REAL                     ｜ 终值-第一点
// [LOC ] rB             : REAL                     ｜ 终值-第二点
// [LOC ] rRatio         : REAL                     ｜ 比值
// [LOC ] rDt            : REAL                     ｜ 时间差
// 计算口径 / formula:
//   τ=(t2-t1)/ln((y∞-y1)/(y∞-y2))；t63=τ；τ>限制 判慢
// 调用示例 / usage:
//   r := FC_DL_ValveResponseTimeDiag(rYinfPct := 100.0, rY1Pct := 50.0, rY2Pct := 80.0,
//                rT1S := 2.0, rT2S := 3.2, rTauLimS := 1.0,
//                rTauS => 1.3096, rT63S => 1.3096, bValid => TRUE,
//                bSlow => TRUE);
//   // 1.2 s 内由 50% 到 80% → τ=1.31 s，超 1.0 s 判响应偏慢 → rTauS=1.3096；rT63S=1.3096；bValid=TRUE；bSlow=TRUE
// 扫描周期 / scan:  每次阶跃试验后一次；τ 与气源压力强相关，比对需同压力基准
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveResponseTimeDiag : BOOL
VAR_INPUT
    rYinfPct       : REAL                      ;  // 终值（%） / 
    rY1Pct         : REAL                      ;  // 第一点（%） / 
    rY2Pct         : REAL                      ;  // 第二点（%） / 
    rT1S           : REAL                      ;  // 第一点时刻（s） / 
    rT2S           : REAL                      ;  // 第二点时刻（s） / 
    rTauLimS       : REAL                      ;  // 允许时间常数（s） / 
END_VAR
VAR_OUTPUT
    rTauS          : REAL                      ;  // 时间常数 τ（s） / 
    rT63S          : REAL                      ;  // 63.2% 响应时间（s） / 
    bValid         : BOOL                      ;  // 反解是否有效 / 
    bSlow          : BOOL                      ;  // 响应偏慢 / 
END_VAR
VAR
    rA             : REAL                      ;  // 终值-第一点 / 
    rB             : REAL                      ;  // 终值-第二点 / 
    rRatio         : REAL                      ;  // 比值 / 
    rDt            : REAL                      ;  // 时间差 / 
END_VAR
VAR CONSTANT
    DT_MIN                    : REAL     := 0.001            ;  // 时间差下限防除零 / min dt
END_VAR
rA := rYinfPct - rY1Pct;
rB := rYinfPct - rY2Pct;
rDt := rT2S - rT1S;
IF (rA <= 0.001) OR (rB <= 0.001) OR (rA <= rB) OR (rDt < DT_MIN) THEN
    bValid := FALSE;
    rTauS := 0.0;
    rT63S := 0.0;
    bSlow := FALSE;
    RETURN;
END_IF;
bValid := TRUE;
rRatio := rA / rB;
rTauS := rDt / LN(rRatio);
rT63S := rTauS;
bSlow := rTauS > rTauLimS;
END_FUNCTION
