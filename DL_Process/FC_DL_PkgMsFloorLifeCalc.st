(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgMsFloorLifeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   湿敏器件（MSL）车间暴露时间（floor life）消耗与剩余核算，含超规降额。
 *   ① floor life 是「在 30 °C/60%RH 以下的累计暴露小时」，不是自然时间：
 *      库房（<5%RH 干燥柜）时间不计入，只有离开干燥环境后的时间才扣；
 *      把自然时间当暴露时间，会让器件提前报废，产线频繁烘烤；
 *   ② 温湿度越限要按 J-STD-033 降额：>30 °C 或 >60%RH 时，该时段按
 *      实际时长的 2 倍计入（本件以 rDerateK 显式传入，默认 2.0）；
 *   ③ 剩余时间归零后必须置 bExpired，并要求烘烤重置（125 °C/24 h 或按
 *      厂商条件）；不允许"还有 0.5 小时所以先用完"这种口径。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IPC/JEDEC J-STD-033D
 *                         第 4 章（floor life 与降额）与表 4-1（MSL 等级对应小时数：
 *                         MSL3=168 h、MSL4=72 h、MSL5=48 h、MSL5a=24 h、MSL6=即时）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 时间 h，温湿度为实测值；MSL 等级 1..6
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nMslLevel    : INT  ｜ 湿敏等级 1..6
// [IN ] rElapsedH    : REAL ｜ 本段在非干燥环境中的实际小时数
// [IN ] rUsedH       : REAL ｜ 此前累计已消耗小时数
// [IN ] rTempC       : REAL ｜ 本段环境温度 °C
// [IN ] rRhPct       : REAL ｜ 本段相对湿度 %
// [IN ] rDerateK     : REAL ｜ 越限降额倍数（默认 2.0）
// [OUT] rFloorLifeH : REAL ｜ 该等级额定小时数
// [OUT] rChargeH    : REAL ｜ 本段计入的小时数（含降额）
// [OUT] rRemainH    : REAL ｜ 剩余小时数
// [OUT] bDerated    : BOOL ｜ 本段是否降额
// [OUT] bExpired    : BOOL ｜ 已超时需烘烤
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: charge = elapsed * (越限? K : 1)；remain = floor - used - charge
// 调用示例 / usage:
//   bOk := FC_DL_PkgMsFloorLifeCalc(nMslLevel := 3, rElapsedH := 6.0, rUsedH := 120.0,
//            rTempC := 32.0, rRhPct := 65.0, rDerateK := 2.0, rFloorLifeH => rFl,
//            rChargeH => rCh, rRemainH => rRm, bDerated => bD, bExpired => bE, bBad => bB);
// 扫描周期 / scan:  每次离开干燥柜/回柜时结算一次（事件触发）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgMsFloorLifeCalc : BOOL
VAR_INPUT
    nMslLevel  : INT;    // 湿敏等级 / MSL level
    rElapsedH  : REAL;   // 本段实际小时 / Elapsed hours
    rUsedH     : REAL;   // 已用小时 / Already consumed
    rTempC     : REAL;   // 温度 / Temperature
    rRhPct     : REAL;   // 湿度 / Relative humidity
    rDerateK   : REAL;   // 降额倍数 / Derating factor
END_VAR
VAR_OUTPUT
    rFloorLifeH : REAL;   // 额定小时 / Rated floor life
    rChargeH    : REAL;   // 本段计入 / Charged hours
    rRemainH    : REAL;   // 剩余 / Remaining
    bDerated    : BOOL;   // 是否降额 / Derated
    bExpired    : BOOL;   // 已超时 / Expired
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_T_LIMIT : REAL := 30.0;    // 温度上限 °C
    DL_RH_LIMIT : REAL := 60.0;   // 湿度上限 %
END_VAR

FC_DL_PkgMsFloorLifeCalc := FALSE;
rFloorLifeH := 0.0; rChargeH := 0.0; rRemainH := 0.0;
bDerated := FALSE; bExpired := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (nMslLevel < 1) OR (nMslLevel > 6) OR (rElapsedH < 0.0) OR (rUsedH < 0.0) OR
   (rDerateK < 1.0) OR (rRhPct < 0.0) OR (rRhPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜等级 → 额定小时（J-STD-033D 表 4-1）
CASE nMslLevel OF
1: rFloorLifeH := 1.0E6;    // 不受限（按 1e6 h 近似代表"无限"）
2: rFloorLifeH := 8760.0;   // 一年
3: rFloorLifeH := 168.0;
4: rFloorLifeH := 72.0;
5: rFloorLifeH := 48.0;
6: rFloorLifeH := 0.0;      // 需即用，离柜即计时为 0
ELSE
    rFloorLifeH := 0.0;
END_CASE;

// 段 3｜降额判定：温度或湿度越限
bDerated := (rTempC > DL_T_LIMIT) OR (rRhPct > DL_RH_LIMIT);
IF bDerated THEN
    rChargeH := rElapsedH * rDerateK;
ELSE
    rChargeH := rElapsedH;
END_IF;

// 段 4｜剩余
rRemainH := rFloorLifeH - rUsedH - rChargeH;
IF rRemainH <= 0.0 THEN
    rRemainH := 0.0;
    bExpired := TRUE;
ELSE
    bExpired := FALSE;
END_IF;

FC_DL_PkgMsFloorLifeCalc := TRUE;
END_FUNCTION
