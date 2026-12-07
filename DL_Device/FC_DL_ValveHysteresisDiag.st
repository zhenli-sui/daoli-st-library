(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveHysteresisDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   同一命令点上行/下行阀位之差为回差，按全行程归一后与厂家限值比对，区分回差与粘滞。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；上行与下行必须取同一命令点（±0.2%），否则回差被行程斜率污染
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rUpPct         : REAL                     ｜ 上行同点阀位（%）
// [IN  ] rDownPct       : REAL                     ｜ 下行同点阀位（%）
// [IN  ] rSpanPct       : REAL                     ｜ 全行程（%）
// [IN  ] rLimitPct      : REAL                     ｜ 允许回差（%）
// [OUT ] rHystPct       : REAL                     ｜ 回差（%FS）
// [OUT ] bOutOfSpec     : BOOL                     ｜ 超厂家限值
// [OUT ] rGapRawPct     : REAL                     ｜ 绝对间隙（%）
// [OUT ] rSeverity      : REAL                     ｜ 回差/限值倍数
// [LOC ] rGap           : REAL                     ｜ 间隙
// [LOC ] rSpan          : REAL                     ｜ 行程钳位
// 计算口径 / formula:
//   gap=|up-down|；hyst=gap/span*100；severity=hyst/limit
// 调用示例 / usage:
//   r := FC_DL_ValveHysteresisDiag(rUpPct := 50.8, rDownPct := 49.6, rSpanPct := 100.0,
//                rLimitPct := 1.0, rHystPct => 1.2, bOutOfSpec => TRUE,
//                rGapRawPct => 1.2, rSeverity => 1.2);
//   // 上行 50.8 / 下行 49.6 → 回差 1.2 %FS，超 1.0 限值 → rHystPct=1.2；bOutOfSpec=TRUE；rGapRawPct=1.2；rSeverity=1.2
// 扫描周期 / scan:  每次行程试验（上行 0→100→0）后一次；静态保位时不可测
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveHysteresisDiag : BOOL
VAR_INPUT
    rUpPct         : REAL                      ;  // 上行同点阀位（%） / 
    rDownPct       : REAL                      ;  // 下行同点阀位（%） / 
    rSpanPct       : REAL                      ;  // 全行程（%） / 
    rLimitPct      : REAL                      ;  // 允许回差（%） / 
END_VAR
VAR_OUTPUT
    rHystPct       : REAL                      ;  // 回差（%FS） / 
    bOutOfSpec     : BOOL                      ;  // 超厂家限值 / 
    rGapRawPct     : REAL                      ;  // 绝对间隙（%） / 
    rSeverity      : REAL                      ;  // 回差/限值倍数 / 
END_VAR
VAR
    rGap           : REAL                      ;  // 间隙 / 
    rSpan          : REAL                      ;  // 行程钳位 / 
END_VAR
VAR CONSTANT
    SPAN_MIN                  : REAL     := 1.0              ;  // 行程下限防除零 / min span
END_VAR
rSpan := rSpanPct;
IF rSpan < SPAN_MIN THEN
    rSpan := SPAN_MIN;
END_IF;
rGap := rUpPct - rDownPct;
rGapRawPct := ABS(rGap);
rHystPct := 100.0 * ABS(rGap) / rSpan;
bOutOfSpec := rHystPct > rLimitPct;
IF rLimitPct > 0.001 THEN
    rSeverity := rHystPct / rLimitPct;
ELSE
    rSeverity := 0.0;
END_IF;
END_FUNCTION
