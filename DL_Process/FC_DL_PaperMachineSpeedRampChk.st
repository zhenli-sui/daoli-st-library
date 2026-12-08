(*============================================================================
 * 名称 (Name)      : FC_DL_PaperMachineSpeedRampChk
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : BOOL
 * 功能 (Function)  : 纸机提速斜坡联锁：校验设定提速速率是否超出断纸风险上限，超限返回 FALSE
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     ok := FC_DL_PaperMachineSpeedRampChk(1050.0, 980.0, 60.0, 3.5);
 *============================================================================*)
FUNCTION FC_DL_PaperMachineSpeedRampChk : BOOL
VAR_INPUT
    spTarget : REAL;  // 目标车速 m/min
    spNow    : REAL;  // 当前车速 m/min
    rampSec  : REAL;  // 允许斜坡时间 s
    maxRate  : REAL;  // 允许最大加速度 (m/min)/s
END_VAR
VAR
    rate : REAL;  // 实际要求加速度
END_VAR
    IF rampSec > 0.0 THEN
        rate := (spTarget - spNow) / rampSec;
    ELSE
        rate := 0.0;
    END_IF;
    IF rate < 0.0 THEN
        rate := -rate;
    END_IF;
    FC_DL_PaperMachineSpeedRampChk := (rate <= maxRate);
END_FUNCTION
