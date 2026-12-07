(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticCapSealScore
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（轧盖密封）
 * 功能 (Function)       :
 *   轧盖（封口）密封质量评分：胶塞压缩率、轧盖扭矩、瓶口直径三项加权打分，
 *   并把"压缩率越界"单列为否决项。
 *   ① 压缩率 = 压缩量 / 胶垫原始厚度，目标 15%~25%：低于 15% 泄漏风险，高于 25%
 *      会切伤胶塞形成颗粒，两侧都不可接受，所以不能用"越大越紧"的单调判据；
 *   ② 压缩量由"铝盖内顶高 − 瓶口高"得出，两个尺寸必须同批次同基准测量，
 *      混用不同量具（投影仪 vs 卡尺）会引入 0.1 mm 级系统差，正好等于一个判据带；
 *   ③ 评分只用于趋势与分选，**不能替代**密封性试验（色水/真空衰减）；本件输出
 *      bPass 仅表示"工艺参数窗内"，注释中明确不得作为放行依据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《中国药典》2020 版四部通则
 *                         0102（注射剂密封性）、EU GMP Annex 1（2022）第 8.56 节
 *                         （轧盖完整性）、ISO 8362-1/-6（玻璃瓶与铝盖尺寸）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT
 * 接口约定 (Contract)   : 长度 mm、扭矩 N·m；评分 0..100
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rCapInnerH   : REAL ｜ 铝盖内顶面到卷边基准的高度（mm）
// [IN ] rFinishH     : REAL ｜ 瓶口密封面高度（mm）
// [IN ] rLinerT      : REAL ｜ 胶垫原始厚度（mm）0.5..5.0
// [IN ] rTorqueNm    : REAL ｜ 实测轧盖扭矩（N·m）
// [IN ] rTorqueMin   : REAL ｜ 扭矩下限（N·m）
// [IN ] rTorqueMax   : REAL ｜ 扭矩上限（N·m）
// [IN ] rVialDiaMm   : REAL ｜ 实测瓶口外径（mm）
// [IN ] rDiaNomMm    : REAL ｜ 瓶口外径标称（mm）
// [IN ] rDiaTolMm    : REAL ｜ 外径公差（mm）
// [OUT] rCompressMm  : REAL ｜ 压缩量（mm）
// [OUT] rCompressPct : REAL ｜ 压缩率（%）
// [OUT] bCompressOk  : BOOL ｜ 压缩率在 15%~25%
// [OUT] bTorqueOk    : BOOL ｜ 扭矩在窗内
// [OUT] bDiaOk       : BOOL ｜ 瓶口直径在公差内
// [OUT] nScore       : INT  ｜ 综合评分 0..100
// [OUT] bPass        : BOOL ｜ 参数窗内（**不作放行依据**）
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 成功         : BOOL
// 计算口径 / formula: C = CAP_INNER − FINISH；PCT = C/LINER×100；评分扣分 40/30/30
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticCapSealScore(rCapInnerH := 6.9, rFinishH := 6.1, rLinerT := 3.2,
//            rTorqueNm := 1.4, rTorqueMin := 1.0, rTorqueMax := 2.0, rVialDiaMm := 20.05,
//            rDiaNomMm := 20.0, rDiaTolMm := 0.2, rCompressMm => rC, rCompressPct => rP,
//            bCompressOk => bCok, bTorqueOk => bTok, bDiaOk => bDok, nScore => nS,
//            bPass => bP, bBad => bB);
// 扫描周期 / scan:  每瓶轧盖后触发一次（事件式）；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticCapSealScore : BOOL
VAR_INPUT
    rCapInnerH  : REAL;   // 铝盖内高 / Cap inner height
    rFinishH    : REAL;   // 瓶口高 / Finish height
    rLinerT     : REAL;   // 胶垫厚 / Liner thickness
    rTorqueNm   : REAL;   // 扭矩 / Torque
    rTorqueMin  : REAL;   // 扭矩下限 / Torque low
    rTorqueMax  : REAL;   // 扭矩上限 / Torque high
    rVialDiaMm  : REAL;   // 瓶口外径 / Vial diameter
    rDiaNomMm   : REAL;   // 标称外径 / Nominal diameter
    rDiaTolMm   : REAL;   // 外径公差 / Diameter tolerance
END_VAR
VAR_OUTPUT
    rCompressMm  : REAL;  // 压缩量 / Compression
    rCompressPct : REAL;  // 压缩率 / Compression percent
    bCompressOk  : BOOL;  // 压缩率合格 / Compression ok
    bTorqueOk    : BOOL;  // 扭矩合格 / Torque ok
    bDiaOk       : BOOL;  // 直径合格 / Diameter ok
    nScore       : INT;   // 评分 / Score
    bPass        : BOOL;  // 参数窗内 / In process window
    bBad         : BOOL;  // 入参非法 / Bad input
END_VAR
VAR
    rDiaDev      : REAL;  // 直径偏差 / Diameter deviation
END_VAR
VAR CONSTANT
    DL_PCT_LO    : REAL := 15.0;   // 压缩率下限 / Compression low
    DL_PCT_HI    : REAL := 25.0;   // 压缩率上限 / Compression high
    DL_LINER_MIN : REAL := 0.5;    // 胶垫下限 / Liner min
    DL_LINER_MAX : REAL := 5.0;    // 胶垫上限 / Liner max
    DL_DEDUCT_C  : INT  := 40;     // 压缩率扣分 / Deduction
    DL_DEDUCT_T  : INT  := 30;     // 扭矩扣分 / Deduction
    DL_DEDUCT_D  : INT  := 30;     // 直径扣分 / Deduction
    DL_PASS_MIN  : INT  := 70;     // 及格分 / Pass score
END_VAR

FC_DL_PharmaAsepticCapSealScore := FALSE;
rCompressMm := 0.0; rCompressPct := 0.0;
bCompressOk := FALSE; bTorqueOk := FALSE; bDiaOk := FALSE;
nScore := 0; bPass := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rLinerT < DL_LINER_MIN) OR (rLinerT > DL_LINER_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF rDiaTolMm <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rTorqueMax <= rTorqueMin THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜压缩量与压缩率
rCompressMm := rCapInnerH - rFinishH;
IF rCompressMm < 0.0 THEN
    // 负压缩量 = 铝盖压根没压到胶塞，属装配异常，不是"略小"
    bBad := TRUE;
    rCompressPct := 0.0;
    RETURN;
END_IF;
rCompressPct := rCompressMm / rLinerT * 100.0;
bCompressOk := (rCompressPct >= DL_PCT_LO) AND (rCompressPct <= DL_PCT_HI);

// 段 3｜扭矩与直径判据
bTorqueOk := (rTorqueNm >= rTorqueMin) AND (rTorqueNm <= rTorqueMax);
rDiaDev := rVialDiaMm - rDiaNomMm;
bDiaOk := (rDiaDev >= -rDiaTolMm) AND (rDiaDev <= rDiaTolMm);

// 段 4｜加权评分：压缩率是否决项，越界直接不及格
nScore := 100;
IF NOT bCompressOk THEN nScore := nScore - DL_DEDUCT_C; END_IF;
IF NOT bTorqueOk   THEN nScore := nScore - DL_DEDUCT_T; END_IF;
IF NOT bDiaOk      THEN nScore := nScore - DL_DEDUCT_D; END_IF;
IF nScore < 0 THEN nScore := 0; END_IF;

bPass := (nScore >= DL_PASS_MIN) AND bCompressOk;

FC_DL_PharmaAsepticCapSealScore := TRUE;
END_FUNCTION
