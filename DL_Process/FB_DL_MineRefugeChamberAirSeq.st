(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineRefugeChamberAirSeq
 * 类型 (Type)           : FB（矿山：避难硐室供氧与正压维持）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山避险
 * 功能 (Function)       : 避险硐室必须维持正压防止有毒气体渗入，并按人数供氧。
 *                         本件按 CO/O2 浓度与压差三路判定：压差跌破即补气、CO 超限
 *                         切闭式循环、O2 低于下限强制供氧；氧气瓶余量按人数与流量
 *                         折算可支撑小时数，低于撤离所需时间即告警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据避难硐室正压与供氧量核算
 *                         惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 支撑时长按当前人数与平均耗氧 25 L/(人·h) 折算。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDpPa        : REAL ｜ 硐室内外压差（Pa）
// [IN ] rO2Pct       : REAL ｜ 氧浓度（%）
// [IN ] rCoPpm       : REAL ｜ 一氧化碳（ppm）
// [IN ] nOccupants   : INT  ｜ 硐内人数
// [IN ] rO2CylM3     : REAL ｜ 氧气瓶余量（m³，标况）
// [IN ] rMinDpPa     : REAL ｜ 最低正压（Pa，默认 100.0）
// [OUT] bPurgeValve  : BOOL ｜ 补气阀
// [OUT] bClosedLoop  : BOOL ｜ 切闭式循环
// [OUT] bForceO2     : BOOL ｜ 强制供氧
// [OUT] rSupportH    : REAL ｜ 氧气可支撑小时数
// [OUT] bShortO2     : BOOL ｜ 供氧不足
// 调用示例 / usage: fbRef(rDpPa := rDp, rO2Pct := rO2, nOccupants := 12, rO2CylM3 := 8.4);
// 扫描周期 / scan:   每 2 s 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineRefugeChamberAirSeq
VAR_INPUT
    bEnable     : BOOL := TRUE;
    rDpPa       : REAL;
    rO2Pct      : REAL := 20.9;
    rCoPpm      : REAL;
    nOccupants  : INT := 1;
    rO2CylM3    : REAL;
    rMinDpPa    : REAL := 100.0;
    rNeedH      : REAL := 96.0;
    rO2PerPersH : REAL := 0.025;
END_VAR
VAR_OUTPUT
    bPurgeValve : BOOL;
    bClosedLoop : BOOL;
    bForceO2    : BOOL;
    rSupportH   : REAL;
    bShortO2    : BOOL;
END_VAR
VAR
    rDemandM3h : REAL;
END_VAR

rSupportH := 0.0;
bShortO2 := FALSE;

IF NOT bEnable THEN
    RETURN;
END_IF

// 正压维持
bPurgeValve := rDpPa < rMinDpPa;

// CO 超 24 ppm 切闭式循环（隔绝外界气体）
bClosedLoop := rCoPpm > 24.0;

// 氧浓度低于 19% 强制供氧
bForceO2 := (rO2Pct < 19.0) OR bClosedLoop;

IF nOccupants < 1 THEN
    nOccupants := 1;
END_IF

rDemandM3h := INT_TO_REAL(nOccupants) * rO2PerPersH;
IF rDemandM3h > 0.0 THEN
    rSupportH := rO2CylM3 / rDemandM3h;
END_IF

bShortO2 := rSupportH < rNeedH;

END_FUNCTION_BLOCK
