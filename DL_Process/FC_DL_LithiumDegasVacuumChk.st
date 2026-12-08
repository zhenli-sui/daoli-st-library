(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumDegasVacuumChk
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : BOOL
 * 功能 (Function)  : 抽真空除气合格判定：真空度低于阈值且维持时间达标方为合格
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     ok := FC_DL_LithiumDegasVacuumChk(-95.0, 45.0, -90.0, 30.0);
 *============================================================================*)
FUNCTION FC_DL_LithiumDegasVacuumChk : BOOL
VAR_INPUT
    vacNow  : REAL;  // 当前真空度 kPa（负值）
    holdSec : REAL;  // 已维持时间 s
    vacTg   : REAL;  // 目标真空度 kPa（负值，越小越强）
    holdTg  : REAL;  // 要求维持时间 s
END_VAR
VAR
    okVac  : BOOL;  // 真空度达标
    okHold : BOOL;  // 时间达标
END_VAR
    okVac  := (vacNow <= vacTg);
    okHold := (holdSec >= holdTg);
    FC_DL_LithiumDegasVacuumChk := okVac AND okHold;
END_FUNCTION
