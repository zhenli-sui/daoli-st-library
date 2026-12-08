(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumTabWeldEnergyCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 极耳焊接能量：按焊接电流、回路电阻与通电时间折算焦耳热能量
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     e := FC_DL_LithiumTabWeldEnergyCalc(1200.0, 0.00018, 0.06);
 *============================================================================*)
FUNCTION FC_DL_LithiumTabWeldEnergyCalc : REAL
VAR_INPUT
    curAmp : REAL;  // 焊接电流 A
    resOhm : REAL;  // 回路总电阻 Ohm
    timeS  : REAL;  // 通电时间 s
END_VAR
VAR
    e : REAL;  // 焊接能量 J
END_VAR
    e := curAmp * curAmp * resOhm * timeS;
    IF e < 0.0 THEN
        e := 0.0;
    END_IF;
    FC_DL_LithiumTabWeldEnergyCalc := e;
END_FUNCTION
