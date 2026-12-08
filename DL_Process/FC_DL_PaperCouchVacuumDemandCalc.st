(*============================================================================
 * 名称 (Name)      : FC_DL_PaperCouchVacuumDemandCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 伏辊真空需求：按网速与定量估算网部脱水所需真空度，供真空泵设定
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     vac := FC_DL_PaperCouchVacuumDemandCalc(900.0, 80.0, 0.0021);
 *============================================================================*)
FUNCTION FC_DL_PaperCouchVacuumDemandCalc : REAL
VAR_INPUT
    wireSpeed : REAL;  // 网速 m/min
    basisWt   : REAL;  // 定量 g/m2
    kFactor   : REAL;  // 机型脱水系数 kPa/(m/min)/(g/m2)
END_VAR
VAR
    vac : REAL;  // 需求真空度 kPa
END_VAR
    vac := kFactor * wireSpeed * basisWt;
    IF vac > 80.0 THEN
        vac := 80.0;
    END_IF;
    FC_DL_PaperCouchVacuumDemandCalc := vac;
END_FUNCTION
