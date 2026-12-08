(*============================================================================
 * 名称 (Name)      : FC_DL_PaperFormationFillerRatioCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 填料配比：按填料绝干量与纤维绝干量折算填料占比，用于灰分控制
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     fr := FC_DL_PaperFormationFillerRatioCalc(320.0, 1480.0);
 *============================================================================*)
FUNCTION FC_DL_PaperFormationFillerRatioCalc : REAL
VAR_INPUT
    fillerDry : REAL;  // 填料绝干量 kg
    fiberDry  : REAL;  // 纤维绝干量 kg
END_VAR
VAR
    tot : REAL;  // 绝干总量 kg
END_VAR
    tot := fillerDry + fiberDry;
    IF tot > 0.0 THEN
        FC_DL_PaperFormationFillerRatioCalc := fillerDry / tot * 100.0;
    ELSE
        FC_DL_PaperFormationFillerRatioCalc := 0.0;
    END_IF;
END_FUNCTION
