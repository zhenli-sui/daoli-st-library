(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassLaminatedAutoclaveCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（夹层高压釜）
 * 功能 (Function)       : 夹层玻璃高压釜周期核算（升温—保压—降温三段）。夹层质量的三条
 *                         命门都在时间轴而非温度点：升温太快 PVB 边缘先熔封、内部空气排不出
 *                         形成气泡；保压不足胶层未完全流动，界面粘结力不够（脱胶）；降温太快
 *                         玻璃与胶层收缩差过大产生翘曲与边缘应力。故本件按三段分别核算并
 *                         给出总周期与速率越限判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 15763.3《建筑用安全玻璃 第3部分：
 *                         夹层玻璃》与 EN 12543 高压釜工艺段划分；分段计时与限速判据独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 温度 °C，速率 °C/min，厚度 mm，时间 min。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTstartC      : REAL ｜ 入釜温度 °C
// [IN   ] rTtargetC     : REAL ｜ 保压温度 °C
// [IN   ] rToutC        : REAL ｜ 出釜环境温度 °C
// [IN   ] rHeatRateCpm  : REAL ｜ 升温速率 °C/min
// [IN   ] rCoolRateCpm  : REAL ｜ 降温速率 °C/min
// [IN   ] rThkMm        : REAL ｜ 合片总厚 mm
// [IN   ] rHoldBaseMin  : REAL ｜ 保压基准时间 min
// [IN   ] rHoldPerMmMin : REAL ｜ 每毫米附加保压 min/mm
// [OUT  ] rHeatMin      : REAL ｜ 升温段 min
// [OUT  ] rHoldMin      : REAL ｜ 保压段 min
// [OUT  ] rCoolMin      : REAL ｜ 降温段 min
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 速率偏高 2 速率越限
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 总周期        : REAL ｜ min，非法时返回 -1.0
// 计算口径 / formula: 升温=(保压温−入釜温)/升温速率；保压=基准+每毫米×总厚；降温=(保压温−环境)/降温速率
// 调用示例 / usage:
//   rT := FC_DL_GlassLaminatedAutoclaveCalc(rTstartC := 25.0, rTtargetC := 135.0,
//           rToutC := 30.0, rHeatRateCpm := 3.0, rCoolRateCpm := 2.0, rThkMm := 12.76,
//           rHoldBaseMin := 45.0, rHoldPerMmMin := 1.5,
//           rHeatMin => rH, rHoldMin => rD, rCoolMin => rC, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每釜装釜前做一次工艺核算，运行中只做限速监视）
// 运行环境 / env:   IEC 61131-3 标准 ST；速率限值为建筑夹层常规区间，光伏双玻另配
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassLaminatedAutoclaveCalc : REAL
VAR_INPUT
    rTstartC      : REAL;   // 入釜温度 [C] / Start temperature [C]
    rTtargetC     : REAL;   // 保压温度 [C] / Holding temperature [C]
    rToutC        : REAL;   // 环境温度 [C] / Ambient temperature [C]
    rHeatRateCpm  : REAL;   // 升温速率 [C/min] / Heating rate [C/min]
    rCoolRateCpm  : REAL;   // 降温速率 [C/min] / Cooling rate [C/min]
    rThkMm        : REAL;   // 合片总厚 [mm] / Total thickness [mm]
    rHoldBaseMin  : REAL;   // 保压基准 [min] / Base hold time [min]
    rHoldPerMmMin : REAL;   // 每毫米附加 [min/mm] / Hold per mm [min/mm]
END_VAR
VAR_OUTPUT
    rHeatMin : REAL;   // 升温段 [min] / Heating segment [min]
    rHoldMin : REAL;   // 保压段 [min] / Holding segment [min]
    rCoolMin : REAL;   // 降温段 [min] / Cooling segment [min]
    nLevel   : INT;    // 等级 / Level
    bBad     : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDeltaH : REAL;   // 升温温差 [C] / Heating span [C]
    rDeltaC : REAL;   // 降温温差 [C] / Cooling span [C]
END_VAR
VAR CONSTANT
    DL_BIG       : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS       : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_HEAT_WARN : REAL := 4.0;      // 升温关注速率 [C/min] / Heating watch rate
    DL_HEAT_MAX  : REAL := 5.0;      // 升温上限速率 [C/min] / Heating limit rate
    DL_COOL_MAX  : REAL := 3.0;      // 降温上限速率 [C/min] / Cooling limit rate
END_VAR

// 段 1｜预置
FC_DL_GlassLaminatedAutoclaveCalc := -1.0;
rHeatMin := 0.0;
rHoldMin := 0.0;
rCoolMin := 0.0;
nLevel := 0;
bBad := FALSE;
rDeltaH := 0.0;
rDeltaC := 0.0;

// 段 2｜非有限拦截
IF NOT (rTstartC > -DL_BIG AND rTstartC < DL_BIG)
   OR NOT (rTtargetC > -DL_BIG AND rTtargetC < DL_BIG)
   OR NOT (rToutC > -DL_BIG AND rToutC < DL_BIG)
   OR NOT (rHeatRateCpm > -DL_BIG AND rHeatRateCpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rCoolRateCpm > -DL_BIG AND rCoolRateCpm < DL_BIG)
   OR NOT (rThkMm > -DL_BIG AND rThkMm < DL_BIG)
   OR NOT (rHoldBaseMin > -DL_BIG AND rHoldBaseMin < DL_BIG)
   OR NOT (rHoldPerMmMin > -DL_BIG AND rHoldPerMmMin < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：两个速率都是分母，须显著为正；厚度与保压基准不得为负
IF (rHeatRateCpm <= DL_EPS) OR (rCoolRateCpm <= DL_EPS) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rThkMm < 0.0) OR (rHoldBaseMin < 0.0) OR (rHoldPerMmMin < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTtargetC < rTstartC THEN
    bBad := TRUE;   // 保压温度低于入釜温度：工艺设定本身就错，不做截断掩盖
    RETURN;
END_IF;

// 段 4｜三段计时
rDeltaH := rTtargetC - rTstartC;
rHeatMin := rDeltaH / rHeatRateCpm;
rHoldMin := rHoldBaseMin + rHoldPerMmMin * rThkMm;
rDeltaC := rTtargetC - rToutC;
IF rDeltaC < 0.0 THEN
    rDeltaC := 0.0;   // 环境高于保压温度属异常工况，降温段按 0 计但由 level 提示
    nLevel := 1;
END_IF;
rCoolMin := rDeltaC / rCoolRateCpm;

// 段 5｜速率分级：降温越限比升温更危险（边缘应力不可逆），优先判 2
IF (rHeatRateCpm > DL_HEAT_MAX) OR (rCoolRateCpm > DL_COOL_MAX) THEN
    nLevel := 2;
ELSIF (rHeatRateCpm > DL_HEAT_WARN) OR (rCoolRateCpm > DL_COOL_MAX * 0.8) THEN
    IF nLevel < 2 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_GlassLaminatedAutoclaveCalc := rHeatMin + rHoldMin + rCoolMin;
END_FUNCTION
