(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsSlotLoadCapacityMatch
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   货位承重与货载匹配：库位不是都能放重货——高层货位梁的许用载荷、
 *   本层已放货载累计、本次货载三者一起判。把"层承重余量"作为入库约束输出，
 *   避免重货被分配到高层面导致梁超载（这类事故往往在一次检修时才被发现）。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 货架承载与货位分配条款、GB 50017 钢结构设计规范梁许用荷载条款
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 层许用载荷 kg、本层已用 kg、本次货载 kg、层号
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rLayerCapKg : REAL                  ｜ 本层许用载荷 [kg]
// [IN  ] rLayerUsedKg: REAL                  ｜ 本层已占用 [kg]
// [IN  ] rLoadKg     : REAL                  ｜ 本次货载 [kg]
// [IN  ] nLayerNo    : INT                   ｜ 层号（1 起，越高折算越低）
// [IN  ] rHeightDerate: REAL                 ｜ 高层折算系数 [0.5~1.0]
// [OUT ] rRemainKg   : REAL                  ｜ 剩余可用 [kg]
// [OUT ] rUsePct     : REAL                  ｜ 占用率 [%]
// [OUT ] bAllowed    : BOOL                  ｜ TRUE = 允许上架
// 计算口径 / formula:
//   有效许用 = rLayerCapKg × (1 − (nLayerNo−1) × (1 − rHeightDerate) / 10)
//   剩余 = 有效许用 − 已用 ；允许 = 剩余 ≥ 本次货载
// 调用示例 / usage:
//   bOk := FC_DL_AsrsSlotLoadCapacityMatch(rLayerCapKg := 3000.0, rLayerUsedKg := 1800.0,
//           rLoadKg := 900.0, nLayerNo := 7, rHeightDerate := 0.7,
//           rRemainKg => rR, rUsePct => rP, bAllowed => bOk);
//     // 有效许用 2460，剩余 660 < 900 → 不允许
// 扫描周期 / scan: 每次入库分配前一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsSlotLoadCapacityMatch : REAL
VAR_INPUT
    rLayerCapKg   : REAL;  // 层许用 [kg]
    rLayerUsedKg  : REAL;  // 已占用 [kg]
    rLoadKg       : REAL;  // 本次货载 [kg]
    nLayerNo      : INT;   // 层号
    rHeightDerate : REAL;  // 高层折算
END_VAR
VAR_OUTPUT
    rRemainKg     : REAL;  // 剩余 [kg]
    rUsePct       : REAL;  // 占用率 [%]
    bAllowed      : BOOL;  // 允许
END_VAR
VAR CONSTANT
    DL_SPAN : REAL := 10.0;
    DL_PCT  : REAL := 100.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rEffCap : REAL;
    rDrop   : REAL;
END_VAR

rRemainKg := 0.0;
rUsePct := 0.0;
bAllowed := FALSE;

// 段 1｜高层折算后的有效许用
rDrop := (DL_PCT - rHeightDerate * DL_PCT) / DL_PCT;
rEffCap := rLayerCapKg * (DL_PCT / DL_PCT - INT_TO_REAL(nLayerNo - 1) * rDrop / DL_SPAN);
IF rEffCap < 0.0 THEN
    rEffCap := 0.0;
END_IF;

// 段 2｜剩余与判定
rRemainKg := rEffCap - rLayerUsedKg;
IF rEffCap > DL_EPS THEN
    rUsePct := rLayerUsedKg / rEffCap * DL_PCT;
END_IF;
IF rRemainKg >= rLoadKg THEN
    bAllowed := TRUE;
END_IF;
FC_DL_AsrsSlotLoadCapacityMatch := rRemainKg;

END_FUNCTION
