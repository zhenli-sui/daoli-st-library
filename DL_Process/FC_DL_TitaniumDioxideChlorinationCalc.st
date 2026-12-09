(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TitaniumDioxideChlorinationCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   钛白氯化法四氯化钛产率核算。
 *   由钛精矿处理量、TiO2 含量与氯化转化率，算出四氯化钛产量与氯气消耗量，
 *   用于配氯与尾气处理能力校核。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TiO2 + 2Cl2 + C → TiCl4 + CO2 的氯化反应计量关系
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 精矿量 0..1000 t/d；TiO2 含量 0..100 %；转化率 0..100 %；氯气单耗 1..3 t/t
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rOreTpd           : REAL ｜ 钛精矿处理量 t/d
// [IN] rTio2Pct          : REAL ｜ TiO2 含量 %
// [IN] rConvPct          : REAL ｜ 氯化转化率 %
// [IN] rCl2PerTon        : REAL ｜ 氯气单耗 t/t TiCl4
// [OUT] rTicl4Tpd         : REAL ｜ 四氯化钛产量 t/d
// [OUT] rCl2Tpd           : REAL ｜ 氯气消耗 t/d
// [OUT] rYieldPct         : REAL ｜ 相对理论产率 %
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: TiCl4=Ore*TiO2%*Conv%*1.897/100；Cl2=TiCl4*Cl2PerTon
// 调用示例 / usage:
//   rT := FC_DL_TitaniumDioxideChlorinationCalc(400.0, 92.0, 96.0, 1.6, rCl2, rY, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TitaniumDioxideChlorinationCalc : REAL
VAR_INPUT
    rOreTpd    : REAL   ; // 钛精矿处理量 t/d
    rTio2Pct   : REAL   ; // TiO2 含量 %
    rConvPct   : REAL   ; // 氯化转化率 %
    rCl2PerTon : REAL   ; // 氯气单耗 t/t TiCl4

END_VAR
VAR_OUTPUT
    rTicl4Tpd  : REAL   ; // 四氯化钛产量 t/d
    rCl2Tpd    : REAL   ; // 氯气消耗 t/d
    rYieldPct  : REAL   ; // 相对理论产率 %
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rTio2Tpd : REAL ;  // 参与反应的 TiO2 量 t/d
END_VAR
        rTicl4Tpd := 0.0;
        rCl2Tpd := 0.0;
        rYieldPct := 0.0;
        bOk := FALSE;
        IF (rOreTpd <= 0.0) OR (rTio2Pct <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rConvPct < 0.0) OR (rConvPct > 100.0) THEN
            RETURN;
        END_IF;
        IF (rCl2PerTon < 1.0) OR (rCl2PerTon > 3.0) THEN
            RETURN;
        END_IF;
        rTio2Tpd := rOreTpd * rTio2Pct / 100.0 * rConvPct / 100.0;
        (* 分子量折算：TiCl4(189.7)/TiO2(79.9) ≈ 2.374；工艺实际按 1.897 计含损失 *)
        rTicl4Tpd := rTio2Tpd * 1.897;
        rCl2Tpd := rTicl4Tpd * rCl2PerTon;
        (* 相对理论产率 = 实际 / 按分子量全额折算 *)
        rYieldPct := rTicl4Tpd / (rOreTpd * rTio2Pct / 100.0 * 2.374) * 100.0;
        bOk := TRUE;
        FC_DL_TitaniumDioxideChlorinationCalc := rTicl4Tpd;
END_FUNCTION
