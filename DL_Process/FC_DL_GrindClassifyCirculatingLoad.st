(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrindClassifyCirculatingLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   磨矿—分级闭路循环负荷（返砂比）按粒级含量法：
 *      C=(β_溢−β_给)/(β_给−β_返)，全部用同一粒级（通常 −0.074 mm）含量。
 *      关键点：分母是"给矿与返砂之差"，不是"溢流减返砂"；用错会把 2.2 算成 5.0，
 *      返砂量随之虚高一倍，直接误导分级机选型与泵池容积校核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 给矿/溢流/返砂同一粒级含量 %、新给矿 t/h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFeedGradePct    : REAL                       ｜ 给矿 −0.074mm 含量 %
// [IN  ] fOverflowPct     : REAL                       ｜ 溢流 −0.074mm 含量 %
// [IN  ] fSandPct         : REAL                       ｜ 返砂 −0.074mm 含量 %
// [IN  ] fFreshTph        : REAL                       ｜ 新给矿 t/h
// [OUT ] fCircLoad        : REAL                       ｜ 循环负荷比 C
// [OUT ] fSandTph         : REAL                       ｜ 返砂量 t/h
// [OUT ] fTotalTph        : REAL                       ｜ 磨机通过量 t/h
// [OUT ] bAbnormal        : BOOL                       ｜ C 超出 1.5~3.0 常规带
// 计算口径 / formula: C=(βo−βf)/(βf−βs)；S=C·Qnew；判据 1.5~3.0 为常规闭路
// 调用示例 / usage:
//   bOk := FC_DL_GrindClassifyCirculatingLoad(fFeedGradePct := 35.0, fOverflowPct := 85.0,
//           fSandPct := 12.0, fFreshTph := 80.0, fCircLoad => fC, fSandTph => fS,
//           fTotalTph => fT);
//   // 期望输出: fC=2.174 fS=173.9 fT=253.9
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrindClassifyCirculatingLoad : BOOL
VAR_INPUT
    fFeedGradePct    : REAL                      ;  // 给矿 −0.074mm 含量 % / Feed fines content
    fOverflowPct     : REAL                      ;  // 溢流 −0.074mm 含量 % / Overflow fines content
    fSandPct         : REAL                      ;  // 返砂 −0.074mm 含量 % / Sand fines content
    fFreshTph        : REAL                      ;  // 新给矿 t/h / Fresh feed rate
END_VAR
VAR_OUTPUT
    fCircLoad        : REAL                      ;  // 循环负荷比 C / Circulating load ratio
    fSandTph         : REAL                      ;  // 返砂量 t/h / Sand return rate
    fTotalTph        : REAL                      ;  // 磨机通过量 t/h / Mill throughput
    bAbnormal        : BOOL                      ;  // C 超出 1.5~3.0 常规带 / Abnormal circulating load
END_VAR

IF (fFreshTph <= 0.0) OR (ABS(fFeedGradePct - fSandPct) < 0.5) THEN
    fCircLoad := 0.0; fSandTph := 0.0; fTotalTph := 0.0; bAbnormal := TRUE;
    FC_DL_GrindClassifyCirculatingLoad := FALSE;
    RETURN;
END_IF;

fCircLoad := (fOverflowPct - fFeedGradePct) / (fFeedGradePct - fSandPct);
IF fCircLoad < 0.0 THEN
    fCircLoad := 0.0; bAbnormal := TRUE;     // 数据矛盾：溢流比给矿还粗
ELSE
    bAbnormal := (fCircLoad < 1.5) OR (fCircLoad > 3.0);
END_IF;

fSandTph  := fCircLoad * fFreshTph;
fTotalTph := fSandTph + fFreshTph;

FC_DL_GrindClassifyCirculatingLoad := bAbnormal = FALSE;

END_FUNCTION
