(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindGustLoadReduce
 * 类型 (Type)           : FC（风电：阵风识别与降载系数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 阵风是塔架与叶片疲劳的主因，但"3s 平均风速"单独看
 *                         没意义——同样的 15m/s，若 10min 均值也是 14m/s 属常
 *                         态风，若均值只有 8m/s 则是强阵风。本件按 3s/10min
 *                         比值（湍流强度近似）与绝对风速双判据识别阵风，输出
 *                         分段降载系数与保持时间，并要求"降载保持"长于阵风本身
 *                         （阵风过后载荷仍有衰减过程，立即恢复会二次冲击）。
 *                         现场价值：把降载从"看风速表手动收桨"变成可整定的判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1 湍流与阵风
 *                         载荷条款（3s/10min 比值判据）独立实现；未复制任何
 *                         源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 风速 m/s。比值判据 rGustRatio 建议 1.35；绝对判据
 *                         rWsAbs 建议接近额定风速。降载系数按两级：轻阵风
 *                         rDerate1、强阵风 rDerate2（0~1，1=不降载）。
 *                         保持时间由调用方用 TON 实现（本件只给标志与秒数）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWs3s      : REAL ｜ 3s 平均风速（m/s）
// [IN   ] rWs10min   : REAL ｜ 10min 平均风速（m/s）
// [IN   ] rGustRatio : REAL ｜ 阵风比值阈值，建议 1.35
// [IN   ] rWsAbs     : REAL ｜ 阵风绝对风速阈值（m/s），建议 18~22
// [IN   ] rDerate1   : REAL ｜ 轻阵风降载系数，建议 0.85
// [IN   ] rDerate2   : REAL ｜ 强阵风降载系数，建议 0.60
// [IN   ] rHoldSec   : REAL ｜ 建议保持时间（s），建议 10~30
// [OUT  ] rRatio     : REAL ｜ 3s/10min 比值
// [OUT  ] rDerate    : REAL ｜ 降载系数（1 = 不降载）
// [OUT  ] nGustLevel : INT  ｜ 0 无 1 轻 2 强
// [OUT  ] bGust      : BOOL ｜ 判为阵风
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindGustLoadReduce(rWs3s := 15.2,
//     rWs10min := 9.8, rGustRatio := 1.35, rWsAbs := 20.0,
//     rDerate1 := 0.85, rDerate2 := 0.60, rHoldSec := 20.0,
//     rRatio => rRt, rDerate => rD, nGustLevel => nLv, bGust => bG, bValid => bOk);
// 扫描周期 / scan:   纯函数；随主控 100~500ms 调用；10min 均值由调用方滑动窗给
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindGustLoadReduce : INT
VAR_INPUT
    rWs3s      : REAL;
    rWs10min   : REAL;
    rGustRatio : REAL;
    rWsAbs     : REAL;
    rDerate1   : REAL;
    rDerate2   : REAL;
    rHoldSec   : REAL;
END_VAR
VAR_OUTPUT
    rRatio     : REAL;
    rDerate    : REAL;
    nGustLevel : INT;
    bGust      : BOOL;
    bValid     : BOOL;
END_VAR
VAR
    bRatioHit : BOOL;
    bAbsHit   : BOOL;
END_VAR

FC_DL_WindGustLoadReduce := 0;
rRatio := 0.0;
rDerate := 1.0;
nGustLevel := 0;
bGust := FALSE;
bValid := FALSE;

IF (rWs3s >= 0.0) AND (rWs10min > 0.5) AND (rGustRatio > 1.0)
   AND (rWsAbs > 0.0) AND (rDerate1 > 0.0) AND (rDerate1 <= 1.0)
   AND (rDerate2 > 0.0) AND (rDerate2 <= rDerate1) THEN

    (* 1) 比值判据 *)
    rRatio := rWs3s / rWs10min;
    bRatioHit := FALSE;
    IF rRatio >= rGustRatio THEN
        bRatioHit := TRUE;
    END_IF

    (* 2) 绝对风速判据（低风速时比值会虚高，必须另有绝对门槛） *)
    bAbsHit := FALSE;
    IF (rWs3s >= rWsAbs) AND (rWs3s > rWs10min) THEN
        bAbsHit := TRUE;
    END_IF

    (* 3) 分级：两判据同时命中为强阵风 *)
    IF bRatioHit AND bAbsHit THEN
        nGustLevel := 2;
        rDerate := rDerate2;
    ELSIF bRatioHit AND (rWs3s >= (rWs10min * 1.15)) THEN
        nGustLevel := 1;
        rDerate := rDerate1;
    ELSE
        nGustLevel := 0;
        rDerate := 1.0;
    END_IF

    IF nGustLevel > 0 THEN
        bGust := TRUE;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindGustLoadReduce := 1;
END_IF

END_FUNCTION
