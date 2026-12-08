(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriGrowingDegreeDayCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   作物生长度日（积温）日增量与累计。
 *   按上下限卡边法计算日均有效温度，返回当日积温与累计积温，
 *   用于生育期预测与收获窗口排程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据积温法的上下限卡边（capped average）算法与生育期热量需求惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 温度 -30..60 ℃；基点 0..20 ℃；上限 20..45 ℃；累计不回溯
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rTmax             : REAL ｜ 当日最高气温 ℃
// [IN] rTmin             : REAL ｜ 当日最低气温 ℃
// [IN] rTbase            : REAL ｜ 生长基点温度 ℃
// [IN] rTcap             : REAL ｜ 发育上限温度 ℃
// [IN] rAccPrev          : REAL ｜ 前日累计积温 ℃·d
// [OUT] rGddDay           : REAL ｜ 当日积温 ℃·d
// [OUT] rGddTotal         : REAL ｜ 累计积温 ℃·d
// 计算口径 / formula: Tmax'=min(Tmax,Tcap), Tmin'=max(Tmin,Tbase)；GDD=max(0,(Tmax'+Tmin')/2-Tbase)
// 调用示例 / usage:
//   rDay := FC_DL_AgriGrowingDegreeDayCalc(28.0, 16.0, 10.0, 35.0, 420.0, rAdd, rTot);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriGrowingDegreeDayCalc : REAL
VAR_INPUT
        rTmax    : REAL ;  // 当日最高温 ℃
        rTmin    : REAL ;  // 当日最低温 ℃
        rTbase   : REAL ;  // 基点温度 ℃
        rTcap    : REAL ;  // 上限温度 ℃
        rAccPrev : REAL ;  // 前期累计 ℃·d

END_VAR
VAR_OUTPUT
        rGddDay   : REAL ;  // 当日积温 ℃·d
        rGddTotal : REAL ;  // 累计积温 ℃·d

END_VAR
VAR
        rHi   : REAL ;  // 卡边后高温
        rLo   : REAL ;  // 卡边后低温
        rMean : REAL ;  // 日均温
END_VAR
        rGddDay := 0.0;
        rGddTotal := rAccPrev;
        (* 上限必须先于基点校验，否则卡边区间为空 *)
        IF rTcap <= rTbase THEN
            FC_DL_AgriGrowingDegreeDayCalc := 0.0;
            RETURN;
        END_IF;
        IF rTmax < rTmin THEN
            FC_DL_AgriGrowingDegreeDayCalc := 0.0;
            RETURN;
        END_IF;
        rHi := rTmax;
        IF rHi > rTcap THEN
            rHi := rTcap;
        END_IF;
        rLo := rTmin;
        IF rLo < rTbase THEN
            rLo := rTbase;
        END_IF;
        rMean := (rHi + rLo) / 2.0;
        rGddDay := rMean - rTbase;
        IF rGddDay < 0.0 THEN
            rGddDay := 0.0;
        END_IF;
        rGddTotal := rAccPrev + rGddDay;
        FC_DL_AgriGrowingDegreeDayCalc := rGddDay;
END_FUNCTION
