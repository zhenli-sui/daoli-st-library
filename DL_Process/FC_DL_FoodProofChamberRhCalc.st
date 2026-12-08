(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodProofChamberRhCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   醒发间相对湿度计算（干湿球法，Magnus 近似）。
 *   由干球温度与湿球温度差算出水汽压，再除以饱和水汽压得 RH。
 *   醒发工艺通常要求 80~85% RH，湿度过低会结皮、过高会滴水塌陷。
 *   Magnus 系数取 17.62/243.12，在 0~60℃ 区间误差小于 0.4%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 WMO 干湿球湿度公式与 Magnus 饱和水汽压近似（Alduchov & Eskridge 系数）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 干球 −10..80℃；湿球不高于干球；气压 80..110 kPa
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rDryBulbC          : REAL   ｜ 干球温度 ℃
// [IN  ] rWetBulbC          : REAL   ｜ 湿球温度 ℃
// [IN  ] rPressureKpa       : REAL   ｜ 大气压 kPa
// [OUT ] rRhPct             : REAL   ｜ 相对湿度 %
// [OUT ] rDewPointC         : REAL   ｜ 露点温度 ℃
// [OUT ] nGrade             : INT    ｜ 0 合适/1 偏低/2 偏高
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: es = 6.112*exp(17.62T/(243.12+T))；e = es_w - gamma*P*(T-Tw)；RH = e/es
// 调用示例 / usage:
//   bOk := FC_DL_FoodProofChamberRhCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodProofChamberRhCalc : BOOL
VAR_INPUT
    rDryBulbC      : REAL   ;  // 干球温度 ℃
    rWetBulbC      : REAL   ;  // 湿球温度 ℃
    rPressureKpa   : REAL   ;  // 大气压 kPa

END_VAR
VAR_OUTPUT
    rRhPct         : REAL   ;  // 相对湿度 %
    rDewPointC     : REAL   ;  // 露点温度 ℃
    nGrade         : INT    ;  // 0 合适/1 偏低/2 偏高
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rEs            : REAL   ;  // 干球饱和水汽压 kPa
    rE             : REAL   ;  // 实际水汽压 kPa
    rGamma         : REAL   ;  // 干湿表系数 kPa/K
END_VAR
VAR CONSTANT
    DL_MAG_A             : REAL   := 17.62      ;  // Magnus 系数 A
    DL_MAG_B             : REAL   := 243.12     ;  // Magnus 系数 B
    DL_MAG_C             : REAL   := 6.112      ;  // Magnus 常数 hPa
    DL_RH_LO             : REAL   := 80.0       ;  // 醒发湿度下限 %
    DL_RH_HI             : REAL   := 85.0       ;  // 醒发湿度上限 %
    DL_HPA               : REAL   := 10.0       ;  // hPa 转 kPa 除数

END_VAR
    bOk := FALSE;
    rRhPct := 0.0;
    rDewPointC := 0.0;
    nGrade := 0;

    // 湿球不得高于干球，否则物理上不可能，多为探头接反
    IF rWetBulbC > rDryBulbC THEN
        RETURN;
    END_IF;
    IF (rDryBulbC < -10.0) OR (rDryBulbC > 80.0) THEN
        RETURN;
    END_IF;
    IF (rPressureKpa < 80.0) OR (rPressureKpa > 110.0) THEN
        RETURN;
    END_IF;

    // 干球饱和水汽压（先算 hPa 再转 kPa），Magnus 式
    rEs := DL_MAG_C * EXP(DL_MAG_A * rDryBulbC / (DL_MAG_B + rDryBulbC)) / DL_HPA;

    // 干湿表系数：通风式取 0.000662*P
    rGamma := 0.000662 * rPressureKpa;

    // 实际水汽压 = 湿球饱和压 - 系数*气压*(干湿球差)
    rE := rEs - rGamma * (rDryBulbC - rWetBulbC);
    IF rE < 0.0 THEN
        rE := 0.0;
    END_IF;

    rRhPct := rE / rEs * 100.0;
    IF rRhPct > 100.0 THEN
        rRhPct := 100.0;
    END_IF;

    // 露点：Magnus 式反解 Td = B*ln(e/6.112)/(A - ln(e/6.112))
    IF rE > 0.0 THEN
        rGamma := LN(rE * DL_HPA / DL_MAG_C);
        rDewPointC := DL_MAG_B * rGamma / (DL_MAG_A - rGamma);
    END_IF;

    // 醒发窗口 80~85%
    IF rRhPct < DL_RH_LO THEN
        nGrade := 1;
    ELSIF rRhPct > DL_RH_HI THEN
        nGrade := 2;
    ELSE
        nGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_FoodProofChamberRhCalc := bOk;
END_FUNCTION
