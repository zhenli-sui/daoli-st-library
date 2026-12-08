(*============================================================================
 * 名称 (Name)      : FC_DL_PaperRewinderTrimLossCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 复卷切边损失率：按母卷幅宽与成品幅宽组合计算切边废料占比
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     trim := FC_DL_PaperRewinderTrimLossCalc(6.2, 4.1, 1.9);
 *============================================================================*)
FUNCTION FC_DL_PaperRewinderTrimLossCalc : REAL
VAR_INPUT
    deckle  : REAL;  // 母卷幅宽 m
    w1      : REAL;  // 成品幅宽组合1 m
    w2      : REAL;  // 成品幅宽组合2 m
END_VAR
VAR
    used : REAL;  // 已用幅宽 m
END_VAR
    used := w1 + w2;
    IF deckle > 0.0 AND used <= deckle THEN
        FC_DL_PaperRewinderTrimLossCalc := (deckle - used) / deckle * 100.0;
    ELSE
        FC_DL_PaperRewinderTrimLossCalc := 0.0;
    END_IF;
END_FUNCTION
