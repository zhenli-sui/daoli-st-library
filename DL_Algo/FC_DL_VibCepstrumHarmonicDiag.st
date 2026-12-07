(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibCepstrumHarmonicDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   倒谱峰定位谐波族：倒频率 q 与转速基频的乘积即"第几阶族的族间隔"。乘积接近
 *      整数（残差 ≤ 0.08）说明这是某阶谐波的族；接近 0.5 的半阶族通常对应松动或
 *      流体激振，而不是齿轮啮合。倒谱的作用是把"谱线族"压成一根峰，避免在频谱上
 *      逐根数边带——边带密集时人眼数不准，倒谱的峰位是唯一的。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入倒谱峰倒频率与转速基频；输出阶次、最近整数阶、残差与族判定
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fQuefrencyS    : REAL                     ｜ 倒谱峰倒频率 s
// [IN  ] fRevHz         : REAL                     ｜ 转速基频 Hz
// [OUT ] fOrder         : REAL                     ｜ 阶次
// [OUT ] nNearest       : INT                      ｜ 最近整数阶
// [OUT ] fResidual      : REAL                     ｜ 阶次残差
// [OUT ] bFamilyFound   : BOOL                     ｜ 族成立
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fRound         : REAL                     ｜ 取整中间量
// 计算口径 / formula:
//   阶次 = q × f转速；残差 = |阶次 − 最近整数|；残差 ≤ 0.08 判族成立
// 调用示例 / usage:
//   r := FC_DL_VibCepstrumHarmonicDiag(fQuefrencyS := 0.0204, fRevHz := 24.5, fOrder => 0.4998,
//                nNearest => 1, fResidual => 0.5002, bFamilyFound => FALSE,
//                bOk => TRUE);
//   // 阶次 0.4998 → 最近整数 1（残差 0.50 不成立），实为半阶族，需按松动判读 → fOrder=0.4998；nNearest=1；fResidual=0.5002；bFamilyFound=FALSE；bOk=TRUE
// 扫描周期 / scan:  每次倒谱分析完成后调用（人工触发或每日一次），纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibCepstrumHarmonicDiag : BOOL
VAR_INPUT
    fQuefrencyS    : REAL                      ;  // 倒谱峰倒频率 s / Quefrency
    fRevHz         : REAL                      ;  // 转速基频 Hz / Rev frequency
END_VAR
VAR_OUTPUT
    fOrder         : REAL                      ;  // 阶次 / Order
    nNearest       : INT                       ;  // 最近整数阶 / Nearest order
    fResidual      : REAL                      ;  // 阶次残差 / Residual
    bFamilyFound   : BOOL                      ;  // 族成立 / Family found
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fRound         : REAL                      ;  // 取整中间量 / Round
END_VAR
VAR CONSTANT
    DL_VB_ORDER_RES           : REAL     := 0.08             ;  // 阶次残差门限 / Residual limit
    DL_VB_ORDER_MAX           : REAL     := 200.0            ;  // 阶次上限 / Order cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibCepstrumHarmonicDiag := FALSE;
fOrder := 0.0; nNearest := 0; fResidual := 0.0; bFamilyFound := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF fQuefrencyS <= 0.0 THEN RETURN; END_IF;
IF fRevHz <= 0.0 THEN RETURN; END_IF;

(* 段 2：阶次与最近整数阶 *)
fOrder := fQuefrencyS * fRevHz;
IF fOrder > DL_VB_ORDER_MAX THEN RETURN; END_IF;
nNearest := REAL_TO_INT(fOrder);
fRound := INT_TO_REAL(nNearest);
IF (fOrder - fRound) >= 0.5 THEN nNearest := nNearest + 1; END_IF;
IF nNearest < 1 THEN nNearest := 1; END_IF;

(* 段 3：残差（相对最近整数阶） *)
fResidual := fOrder - INT_TO_REAL(nNearest);
IF fResidual < 0.0 THEN fResidual := -fResidual; END_IF;

(* 段 4：族判定 *)
bFamilyFound := fResidual <= DL_VB_ORDER_RES;
bOk := TRUE;
FC_DL_VibCepstrumHarmonicDiag := bFamilyFound;
END_FUNCTION
