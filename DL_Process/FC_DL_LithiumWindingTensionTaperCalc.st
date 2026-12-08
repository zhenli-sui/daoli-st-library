(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumWindingTensionTaperCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 卷绕张力锥度：按初始张力、锥度系数与当前卷径比折算实时张力设定
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     t := FC_DL_LithiumWindingTensionTaperCalc(45.0, 0.35, 0.72);
 *============================================================================*)
FUNCTION FC_DL_LithiumWindingTensionTaperCalc : REAL
VAR_INPUT
    t0     : REAL;  // 初始（芯部）张力 N
    taper  : REAL;  // 锥度系数 0~0.8
    radRat : REAL;  // 当前卷径/满卷径 0~1
END_VAR
VAR
    t : REAL;  // 实时张力 N
END_VAR
    IF radRat < 0.0 THEN
        radRat := 0.0;
    END_IF;
    t := t0 * (1.0 - taper * radRat);
    IF t < 0.0 THEN
        t := 0.0;
    END_IF;
    FC_DL_LithiumWindingTensionTaperCalc := t;
END_FUNCTION
