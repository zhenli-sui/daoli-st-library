(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShakeoutSandReclaimRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造旧砂回用
 * 功能 (Function)       :
 *   落砂旧砂回用率与系统补砂量核算。
 *   ① 回用率的分母是**落砂总量**，不是新砂投入量；用新砂做分母会算出
 *      “回用率 300%”这类荒谬值，而现场报表里这种错并不少见；
 *   ② 补砂量要按**砂铁比**推系统消耗，而不是“进多少出多少”：
 *      铸件带走、除尘抽走、粘砂烧损三项合计通常 3%~8%；
 *   ③ 回用率骤降往往是除尘抽走过量或旧砂温度过高（>60 °C 使水分蒸发），
 *      本件把旧砂温度作为输出条件之一，便于定位而不是只看一个百分比。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 4 卷
 *                         （造型材料）第 6 章旧砂再生与回用；GB/T 2684 旧砂
 *                         性能测定；砂铁比与旧砂烧损典型值 3%~8%
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 质量按 kg/h；温度按 °C
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rShakeoutKgH : 落砂总量 kg/h（含砂与铸件，需扣除铸件）
//   rCastingKgH  : 同时间段产出铸件质量 kg/h
//   rReclaimKgH  : 实际回用到混砂的旧砂量 kg/h
//   rLossPct     : 系统砂损失率 %（铸件带走+除尘+烧损，典型 3..8）
//   rSandTempC   : 回用旧砂温度 °C
// 输出：
//   rSandKgH     : 实际落砂量（扣除铸件）kg/h
//   rReclaimPct  : 回用率 %
//   rMakeupKgH   : 需补充新砂 kg/h
//   bTempOk      : 旧砂温度是否 ≤60 °C（超温会带走水分、紧实率失真）
// 计算口径 / formula:
//   sand = shakeout − casting ；reclaim% = reclaim/sand×100
//   makeup = sand × loss%/100
// 调用示例 / usage:
//   bOk := FC_DL_ShakeoutSandReclaimRateCalc(rShakeoutKgH := 120000.0,
//            rCastingKgH := 15000.0, rReclaimKgH := 98000.0, rLossPct := 5.0,
//            rSandTempC := 52.0, rReclaimPct => rR, rMakeupKgH => rM);
// 扫描周期 / 每班统计一次；在线可用 10 min 滑动窗
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ShakeoutSandReclaimRateCalc : BOOL
VAR_INPUT
    rShakeoutKgH : REAL;
    rCastingKgH  : REAL;
    rReclaimKgH  : REAL;
    rLossPct     : REAL;
    rSandTempC   : REAL;
END_VAR
VAR_OUTPUT
    rSandKgH    : REAL;
    rReclaimPct : REAL;
    rMakeupKgH  : REAL;
    bTempOk     : BOOL;
    nErr        : INT;   // 0 正常 / 1 落砂量非法 / 2 铸件量非法或超过落砂量 / 3 回用量非法 / 4 损失率非法 / 5 温度为负
END_VAR

// 段 1｜预置
rSandKgH := 0.0;
rReclaimPct := 0.0;
rMakeupKgH := 0.0;
bTempOk := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rShakeoutKgH <= 0.0) OR (rShakeoutKgH > 5000000.0) THEN
    nErr := 1;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;
IF (rCastingKgH < 0.0) OR (rCastingKgH >= rShakeoutKgH) THEN
    nErr := 2;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;
IF (rReclaimKgH < 0.0) OR (rReclaimKgH > rShakeoutKgH) THEN
    nErr := 3;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;
IF (rLossPct < 0.0) OR (rLossPct > 30.0) THEN
    nErr := 4;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;
IF rSandTempC < 0.0 THEN
    nErr := 5;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜落砂量（扣铸件）
rSandKgH := rShakeoutKgH - rCastingKgH;

// 段 4｜回用率（分母为落砂量）
IF rSandKgH > 0.0 THEN
    rReclaimPct := rReclaimKgH / rSandKgH * 100.0;
ELSE
    nErr := 2;
    FC_DL_ShakeoutSandReclaimRateCalc := FALSE;
    RETURN;
END_IF;

// 段 5｜补砂量与温度判据
rMakeupKgH := rSandKgH * rLossPct / 100.0;
IF rSandTempC <= 60.0 THEN
    bTempOk := TRUE;
END_IF;
FC_DL_ShakeoutSandReclaimRateCalc := TRUE;
END_FUNCTION
