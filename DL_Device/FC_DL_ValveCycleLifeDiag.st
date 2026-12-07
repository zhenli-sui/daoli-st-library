(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveCycleLifeDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   阀门动作次数寿命：按 Miner 线性累积把已动作次数折成寿命消耗率，输出剩余次数与换阀预警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；按次数线性累积（等幅载荷），不同行程需先用行程权重折算再加总
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCycles        : DINT                     ｜ 已动作次数
// [IN  ] nRated         : DINT                     ｜ 额定动作次数
// [IN  ] rWarnPct       : REAL                     ｜ 预警阈值（%）
// [OUT ] rUsedPct       : REAL                     ｜ 寿命消耗（%）
// [OUT ] nRemain        : DINT                     ｜ 剩余次数
// [OUT ] bWarn          : BOOL                     ｜ 达预警
// [OUT ] bExpired       : BOOL                     ｜ 超寿命
// [LOC ] rUsed          : REAL                     ｜ 消耗率
// [LOC ] nRat           : DINT                     ｜ 额定钳位
// 计算口径 / formula:
//   used=n/n_rated*100；remain=n_rated-n；used≥warn 预警；≥100% 超寿命
// 调用示例 / usage:
//   r := FC_DL_ValveCycleLifeDiag(nCycles := 820000, nRated := 1000000, rWarnPct := 80.0,
//                rUsedPct => 82.0, nRemain => 180000, bWarn => TRUE,
//                bExpired => FALSE);
//   // 已动作 82 万次 / 额定 100 万 → 消耗 82%，进入预警 → rUsedPct=82.0；nRemain=180000；bWarn=TRUE；bExpired=FALSE
// 扫描周期 / scan:  每次阀位跨越 5% 行程时计一次动作；每班汇总一次判据
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveCycleLifeDiag : BOOL
VAR_INPUT
    nCycles        : DINT                      ;  // 已动作次数 / 
    nRated         : DINT                      ;  // 额定动作次数 / 
    rWarnPct       : REAL                      ;  // 预警阈值（%） / 
END_VAR
VAR_OUTPUT
    rUsedPct       : REAL                      ;  // 寿命消耗（%） / 
    nRemain        : DINT                      ;  // 剩余次数 / 
    bWarn          : BOOL                      ;  // 达预警 / 
    bExpired       : BOOL                      ;  // 超寿命 / 
END_VAR
VAR
    rUsed          : REAL                      ;  // 消耗率 / 
    nRat           : DINT                      ;  // 额定钳位 / 
END_VAR
VAR CONSTANT
    RATED_MIN                 : DINT     := 1                ;  // 额定次数下限 / min rated
END_VAR
nRat := nRated;
IF nRat < RATED_MIN THEN
    nRat := RATED_MIN;
END_IF;
rUsed := 100.0 * DINT_TO_REAL(nCycles) / DINT_TO_REAL(nRat);
rUsedPct := rUsed;
nRemain := nRat - nCycles;
IF nRemain < 0 THEN
    nRemain := 0;
END_IF;
bWarn := rUsed >= rWarnPct;
bExpired := rUsed >= 100.0;
END_FUNCTION
