(*============================================================================
 * 名称 (Name)      : FC_DL_LithiumCellAgingCapacityCalc
 * 类别 (Category)  : DL_Process
 * 类型 (Type)      : FUNCTION : REAL
 * 功能 (Function)  : 老化容量保持率：按老化后放电容量与老化前基准容量折算保持率百分比
 * 溯源 (Provenance): 道莅原创（自研线/R160 行业族，clean-room 自写，未复制任何上游代码）
 * 参数 (Params)    : 见下方 VAR_INPUT 逐条注释（工程单位已标注）
 * 兼容 (Env)       : CODESYS V3.5 / RuSTy IEC 61131-3 第3版；无平台专有扩展
 * 扫描 (Scan)      : 纯函数，无内部状态保持，可在任意扫描周期调用
 * 质量 (Quality)   : T2（溯源+参数名可读+调用示例；运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)     : R160 ｜ 免责 (Notice) : 本件 MIT，可商用
 *----------------------------------------------------------------------------
 * 调用示例 (Example):
 *     ret := FC_DL_LithiumCellAgingCapacityCalc(49.2, 52.0);
 *============================================================================*)
FUNCTION FC_DL_LithiumCellAgingCapacityCalc : REAL
VAR_INPUT
    capAfter : REAL;  // 老化后放电容量 Ah
    capBase  : REAL;  // 老化前基准容量 Ah
END_VAR
VAR
    ret : REAL;  // 容量保持率 %
END_VAR
    IF capBase > 0.0 THEN
        ret := capAfter / capBase * 100.0;
    ELSE
        ret := 0.0;
    END_IF;
    FC_DL_LithiumCellAgingCapacityCalc := ret;
END_FUNCTION
