(*==============================================================================
 * 组件名称 (Component)  : FC_AlarmSetBitDword
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   置位/清零 32 位报警字；索引越界返回原值（不破坏报警字）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwFlags        : DWORD                  报警字
//   iAlarmIdx      : INT                    报警位索引 0..31
//   bActive        : BOOL                   TRUE=置位 FALSE=清零
// 计算口径 / formula: 置位用 OR，清零用 AND NOT；索引越界原样返回
// 调用示例 / usage:
//   DWORD := FC_AlarmSetBitDword(16#01, 1, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AlarmSetBitDword : DWORD
VAR_INPUT
    dwFlags : DWORD;   // 报警字
    iAlarmIdx : INT;   // 报警位索引 0..31
    bActive : BOOL;   // TRUE=置位 FALSE=清零
END_VAR
    IF (iAlarmIdx < 0) OR (iAlarmIdx > 31) THEN
        FC_AlarmSetBitDword := dwFlags;
    ELSIF bActive THEN
        FC_AlarmSetBitDword := dwFlags OR SHL(DWORD#16#1, iAlarmIdx);
    ELSE
        FC_AlarmSetBitDword := dwFlags AND (NOT SHL(DWORD#16#1, iAlarmIdx));
    END_IF;
END_FUNCTION
