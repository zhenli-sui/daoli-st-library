(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperPressNipLinearLoad
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（压榨线压）
 * 功能 (Function)       : 压榨线压、压区比压与驻留时间核算。线压由加载总力除以辊面
 *                         幅宽得 kN/m；比压再除以压区宽度得 kPa；驻留时间 = 压区宽度
 *                         除以毛布线速。驻留过长会把已脱出的水回吸（回湿），故线压
 *                         与车速必须联合判定，单看线压会漏判高速下的回湿。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第四册压榨章
 *                         线压/比压定义与 TAPPI TIP 0404-45 压区驻留时间口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 力 kN、幅宽 m、压区宽度 mm、线速 m/min；
 *                         线压 kN/m，比压 kPa，驻留 ms。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rForceKn   : REAL ｜ 加载总力 kN（两侧油缸之和）
// [IN   ] rWidthM    : REAL ｜ 辊面幅宽 m
// [IN   ] rNipMm     : REAL ｜ 压区宽度 mm
// [IN   ] rFeltMpm   : REAL ｜ 毛布线速 m/min
// [IN   ] rTargetKnM : REAL ｜ 目标线压 kN/m
// [OUT  ] rLineKnM   : REAL ｜ 实际线压 kN/m
// [OUT  ] rSpecKpa   : REAL ｜ 压区比压 kPa
// [OUT  ] rDwellMs   : REAL ｜ 驻留时间 ms
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 线压       : REAL ｜ kN/m，非法时返回 -1.0
// 计算口径 / formula: 线压=F/L [kN/m]；比压=线压/(b/1000) [kPa]；
//                     驻留=(b/1000)/(v/60)·1000 [ms]
// 调用示例 / usage:
//   rP := FC_DL_PaperPressNipLinearLoad(rForceKn := 420.0, rWidthM := 5.6, rNipMm := 85.0,
//           rFeltMpm := 780.0, rTargetKnM := 75.0,
//           rLineKnM => rL, rSpecKpa => rSp, rDwellMs => rD, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  200 ms 周期（随线速与加载压力刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；无厂商依赖；压区宽度取实测或靴压模型给定
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperPressNipLinearLoad : REAL
VAR_INPUT
    rForceKn   : REAL;   // 加载总力 [kN] / Total nip force [kN]
    rWidthM    : REAL;   // 幅宽 [m] / Roll face width [m]
    rNipMm     : REAL;   // 压区宽度 [mm] / Nip width [mm]
    rFeltMpm   : REAL;   // 毛布线速 [m/min] / Felt speed [m/min]
    rTargetKnM : REAL;   // 目标线压 [kN/m] / Target linear load [kN/m]
END_VAR
VAR_OUTPUT
    rLineKnM   : REAL;   // 线压 [kN/m] / Linear load [kN/m]
    rSpecKpa   : REAL;   // 比压 [kPa] / Specific nip pressure [kPa]
    rDwellMs   : REAL;   // 驻留 [ms] / Dwell time [ms]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNipM      : REAL;   // 压区宽度 [m] / Nip width [m]
    rDevRatio  : REAL;   // 相对偏差 [-] / Relative deviation [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperPressNipLinearLoad := -1.0;
rLineKnM := 0.0;
rSpecKpa := 0.0;
rDwellMs := 0.0;
nLevel := 0;
bBad := FALSE;
rNipM := 0.0;
rDevRatio := 0.0;

// 段 2｜非有限拦截
IF NOT (rForceKn > -DL_BIG AND rForceKn < DL_BIG)
   OR NOT (rWidthM > -DL_BIG AND rWidthM < DL_BIG)
   OR NOT (rNipMm > -DL_BIG AND rNipMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rFeltMpm > -DL_BIG AND rFeltMpm < DL_BIG)
   OR NOT (rTargetKnM > -DL_BIG AND rTargetKnM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：负力=油缸反向（卸压变负压），宽度与线速须正
IF rForceKn <= 0.0 OR rWidthM <= DL_EPS OR rNipMm <= DL_EPS OR rFeltMpm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetKnM <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜线压与比压
rLineKnM := rForceKn / rWidthM;
rNipM := rNipMm / 1000.0;
rSpecKpa := rLineKnM / rNipM;

// 段 5｜驻留时间：压区宽度 ÷ 线速，换算到 ms
rDwellMs := (rNipM / (rFeltMpm / 60.0)) * 1000.0;
IF NOT (rDwellMs > -DL_BIG AND rDwellMs < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级（相对目标线压 5% / 10%）
rDevRatio := (rLineKnM - rTargetKnM) / rTargetKnM;
IF rDevRatio < 0.0 THEN
    rDevRatio := -rDevRatio;
END_IF;
IF rDevRatio >= 0.10 THEN
    nLevel := 2;
ELSIF rDevRatio >= 0.05 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperPressNipLinearLoad := rLineKnM;
END_FUNCTION
