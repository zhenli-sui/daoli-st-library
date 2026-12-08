(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumCoatingArealLoadCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 涂布面密度：按涂布质量、涂布面积与双面系数折算单面面密度 mg/cm2
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     load := FC_DL_LithiumCoatingArealLoadCalc(48.0, 0.85, 2.0);
 *============================================================================*)
FUNCTION FC_DL_LithiumCoatingArealLoadCalc : REAL
VAR_INPUT
    coatMass : REAL;  // 涂布干重 g
    coatArea : REAL;  // 涂布面积 m2
    sides    : REAL;  // 涂布面数（1 或 2）
END_VAR
VAR
    perSide : REAL;  // 单面质量 g
END_VAR
    IF coatArea > 0.0 AND sides > 0.0 THEN
        perSide := coatMass / sides;
        FC_DL_LithiumCoatingArealLoadCalc := perSide / (coatArea * 10000.0) * 1000.0;
    ELSE
        FC_DL_LithiumCoatingArealLoadCalc := 0.0;
    END_IF;
END_FUNCTION
