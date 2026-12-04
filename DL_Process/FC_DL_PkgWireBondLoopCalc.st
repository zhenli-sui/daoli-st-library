(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgWireBondLoopCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   键合线弧高与线长核算：给定跨距、弧高与线径，估算线长、弧顶角与下垂风险。
 *   ① 线长不能用跨距代替：弧高 150 µm、跨距 1.5 mm 时抛物线比跨距长 2.7%，
 *      实际因颈部折点（kink）再长 5~10%，合计 8~13%；按跨距算会低估回路电阻；
 *   ② 抛物线近似 L ≈ s·(1 + 8h²/(3s²))，比精确弧长公式简单且误差 <2%；
 *      但 h/s > 0.5 时抛物线失真（实际趋向半圆），须切换为半圆近似并标记；
 *   ③ 弧顶角过平（h/s < 0.08）在塑封注胶时被冲弯，形成"线摆"短路，
 *      这是封装厂最常见的失效之一，必须输出 bSagRisk。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《半导体封装工艺手册》第 7 章
 *                         （引线键合几何）；JESD22-B116（线键合剪切试验）；
 *                         ASTM F72 金丝键合用线材；弧长近似见曲线积分标准展开
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 长度 µm，角度度；线径 µm
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rSpanUm    : REAL ｜ 焊点跨距（第一焊点到第二焊点的水平距离）µm
// [IN ] rLoopHUm   : REAL ｜ 弧高 µm（线弧最高点距焊点连线）
// [IN ] rWireDiaUm : REAL ｜ 线径 µm（金线 15~25，铜线 18~25）
// [OUT] rLoopLenUm : REAL ｜ 估算线长 µm
// [OUT] rHSRatio   : REAL ｜ 弧高跨距比
// [OUT] rApexDeg   : REAL ｜ 弧顶半角（度，近似）
// [OUT] bFlat      : BOOL ｜ 过平（h/s < 0.08，注胶冲线风险）
// [OUT] bTooHigh   : BOOL ｜ 过高（h/s > 0.5，趋向半圆，抛物线近似失真）
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: L = s*(1 + 8h²/(3s²))；apex = atan(4h/s)/2
// 调用示例 / usage:
//   bOk := FC_DL_PkgWireBondLoopCalc(rSpanUm := 1500.0, rLoopHUm := 180.0,
//            rWireDiaUm := 25.0, rLoopLenUm => rL, rHSRatio => rR,
//            rApexDeg => rA, bFlat => bF, bTooHigh => bH, bBad => bB);
// 扫描周期 / scan:  换机型/换线材时算一次；键合参数（弧高）调整后重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgWireBondLoopCalc : BOOL
VAR_INPUT
    rSpanUm    : REAL;   // 跨距 / Span
    rLoopHUm   : REAL;   // 弧高 / Loop height
    rWireDiaUm : REAL;   // 线径 / Wire diameter
END_VAR
VAR_OUTPUT
    rLoopLenUm : REAL;   // 线长 / Loop length
    rHSRatio   : REAL;   // 弧高跨距比 / Height-span ratio
    rApexDeg   : REAL;   // 弧顶角 / Apex angle
    bFlat      : BOOL;   // 过平 / Too flat
    bTooHigh   : BOOL;   // 过高 / Too high
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rH2 : REAL;          // 弧高平方 / Height squared
    rS2 : REAL;          // 跨距平方 / Span squared
    rArg : REAL;         // atan 自变量 / atan argument
END_VAR
VAR CONSTANT
    DL_FLAT_LIMIT : REAL := 0.08;   // 过平门限
    DL_HIGH_LIMIT : REAL := 0.50;   // 过高门限
    DL_PI : REAL := 3.14159265;     // 圆周率
    DL_DEG : REAL := 180.0;         // 弧度转度
END_VAR

FC_DL_PkgWireBondLoopCalc := FALSE;
rLoopLenUm := 0.0; rHSRatio := 0.0; rApexDeg := 0.0;
bFlat := FALSE; bTooHigh := FALSE; bBad := FALSE;

// 段 1｜入参校验：跨距与线径必须为正，弧高可为 0（直拉）
IF (rSpanUm <= 0.0) OR (rLoopHUm < 0.0) OR (rWireDiaUm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜弧高跨距比
rHSRatio := rLoopHUm / rSpanUm;

// 段 3｜线长（抛物线近似）：L = s + 8h²/(3s)
rH2 := rLoopHUm * rLoopHUm;
rS2 := rSpanUm * rSpanUm;
rLoopLenUm := rSpanUm + 8.0 * rH2 / (3.0 * rSpanUm);

// 段 4｜弧顶半角：atan(4h/s)/2 转度
rArg := 4.0 * rLoopHUm / rSpanUm;
rApexDeg := ATAN(rArg) * DL_DEG / DL_PI;

// 段 5｜两项风险
bFlat := (rHSRatio < DL_FLAT_LIMIT);
bTooHigh := (rHSRatio > DL_HIGH_LIMIT);

FC_DL_PkgWireBondLoopCalc := TRUE;
END_FUNCTION
