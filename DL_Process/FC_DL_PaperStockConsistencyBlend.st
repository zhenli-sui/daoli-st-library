(*============================================================================
 * 名称 (Name)      : FC_DL_PaperStockConsistencyBlend
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 双组分配浆：按两股浆流流量与浓度计算混合后浓度，并给出与目标浓度偏差
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     dev := FC_DL_PaperStockConsistencyBlend(120.0, 3.2, 80.0, 4.6, 3.8);
 *============================================================================*)
FUNCTION FC_DL_PaperStockConsistencyBlend : REAL
VAR_INPUT
    flowA  : REAL;   // 主浆流量 m3/h
    consA  : REAL;   // 主浆浓度 %
    flowB  : REAL;   // 辅浆流量 m3/h
    consB  : REAL;   // 辅浆浓度 %
    consTg : REAL;   // 目标混合浓度 %
END_VAR
VAR
    total  : REAL;   // 混合总流量 m3/h
    cmix   : REAL;   // 混合浓度 %
END_VAR
    total := flowA + flowB;
    IF total > 0.0 THEN
        cmix := (flowA * consA + flowB * consB) / total;
    ELSE
        cmix := 0.0;
    END_IF;
    FC_DL_PaperStockConsistencyBlend := cmix - consTg;
END_FUNCTION
