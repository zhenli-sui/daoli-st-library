(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumFormationCurrentStepCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 化成工步电流：按电芯标称容量与工步倍率折算该步恒流值
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     cur := FC_DL_LithiumFormationCurrentStepCalc(52.0, 0.05);
 *============================================================================*)
FUNCTION FC_DL_LithiumFormationCurrentStepCalc : REAL
VAR_INPUT
    capAh : REAL;  // 标称容量 Ah
    cRate : REAL;  // 工步倍率 C
END_VAR
VAR
    cur : REAL;  // 恒流设定值 A
END_VAR
    cur := capAh * cRate;
    IF cur < 0.0 THEN
        cur := 0.0;
    END_IF;
    FC_DL_LithiumFormationCurrentStepCalc := cur;
END_FUNCTION
