(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PharmaFluidBedDryEndpoint
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   流化床干燥终点判定：由进出风含湿量差与风量算瞬时失水速率，积分得累计失水，
 *   再按干基物料平衡推算实时含水量（LOD），到目标值判终点。
 *   不按"固定干燥时间"判终点：进风湿度随季节变化，同一时间下夏季物料含水量
 *   比冬季高 1~2 个百分点，固定时间必然出现"夏天粘冲、冬天裂片"。
 *   含湿量单位必须统一为 kg 水/kg 干空气：用 g/kg 会让失水量差 1000 倍，
 *   现场表现为"算了半小时 LOD 还是 0"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《Fluidization Engineering》第 12 章（流化床干燥）、中国药典 2020 版
 *                         通则 0831（干燥失重测定法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 含湿量 kg/kg 干空气；LOD 为湿基百分比；rWetKg 为投料湿料质量 [kg]
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rAirKgS    干空气质量流量 [kg/s]（由风量与密度折算后传入）
//   rXin/rXout 进/出风含湿量 [kg 水/kg 干空气]
//   rWetKg     投料湿料质量 [kg]；rLod0 初始含水率 [%]（湿基）
//   rTargetLod 目标含水率 [%]（湿基）
//   rDt        采样间隔 [s]；bStart 上升沿重新开始计时与积分
// 计算口径 / formula:
//   失水速率 = ṁ_air·(Xout - Xin) [kg/s]
//   初始水 = rWetKg·LOD0/100；干料 = rWetKg - 水
//   LOD = 水/(水+干料)×100；到 rTargetLod 判终点
// 调用示例 / usage:
//   fbD(rAirKgS := 1.8, rXin := 0.008, rXout := 0.021, rWetKg := 300.0,
//       rLod0 := 28.0, rTargetLod := 2.0, rDt := 1.0, bStart := bCharge,
//       rLod => rL, rEvapKgS => rE, bEndpoint => bEnd);
// 扫描周期 / 1 s
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PharmaFluidBedDryEndpoint
VAR_INPUT
    rAirKgS    : REAL;
    rXin       : REAL;
    rXout      : REAL;
    rWetKg     : REAL;
    rLod0      : REAL;
    rTargetLod : REAL;
    rDt        : REAL;
    bStart     : BOOL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    rLod        : REAL;   // 实时含水率 [%] 湿基
    rEvapKgS    : REAL;   // 瞬时失水 [kg/s]
    rTotalEvapKg: REAL;   // 累计失水 [kg]
    rWaterKg    : REAL;   // 当前含水量 [kg]
    rSolidKg    : REAL;   // 干料量 [kg]
    bEndpoint   : BOOL;
    bNoEvap     : BOOL;   // 失水速率为 0（风量或含湿差为 0）
    bInit       : BOOL;
END_VAR
VAR
    rW    : REAL;
    rS    : REAL;
    rEv   : REAL;
    rT    : REAL;
    bPrev : BOOL;
    bOn   : BOOL;
END_VAR

bInit := FALSE;
IF bReset THEN
    bOn := FALSE;
END_IF;

IF bStart AND (NOT bPrev) THEN
    // 段 1｜投料：按初始 LOD 建立干湿平衡
    rT := rLod0;
    IF rT > 99.0 THEN
        rT := 99.0;
    END_IF;
    IF rT < 0.0 THEN
        rT := 0.0;
    END_IF;
    rW := rWetKg * rT / 100.0;
    rS := rWetKg - rW;
    IF rS < 0.0 THEN
        rS := 0.0;
    END_IF;
    rTotalEvapKg := 0.0;
    bEndpoint := FALSE;
    bOn := TRUE;
    bInit := TRUE;
END_IF;
bPrev := bStart;

IF bOn AND (rDt > 0.0) THEN
    // 段 2｜瞬时失水：进出风含湿量差 × 干风质量流量
    rEv := rAirKgS * (rXout - rXin);
    IF rEv < 0.0 THEN
        rEv := 0.0;
    END_IF;
    rEvapKgS := rEv;
    bNoEvap := (rEv <= 1.0E-6);

    // 段 3｜积分到含水量，不允许为负
    rW := rW - rEv * rDt;
    IF rW < 0.0 THEN
        rW := 0.0;
    END_IF;
    rTotalEvapKg := rTotalEvapKg + rEv * rDt;

    // 段 4｜湿基 LOD
    IF (rW + rS) > 1.0E-9 THEN
        rLod := rW / (rW + rS) * 100.0;
    ELSE
        rLod := 0.0;
    END_IF;

    IF rLod <= rTargetLod THEN
        bEndpoint := TRUE;
    END_IF;
ELSE
    rEvapKgS := 0.0;
END_IF;

rWaterKg := rW;
rSolidKg := rS;
END_FUNCTION_BLOCK
