(*==============================================================================
 * 组件名称 (Component)  : FC_StateNextOnError
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   故障切入故障状态；任何状态下故障都立即生效，优先级最高。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iCurState      : INT                    当前状态
//   bFault         : BOOL                   故障标志
//   iFaultState    : INT                    故障状态
// 计算口径 / formula: 故障为真无条件切入故障态
// 调用示例 / usage:
//   INT := FC_StateNextOnError(1, TRUE, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StateNextOnError : INT
VAR_INPUT
    iCurState : INT;   // 当前状态
    bFault : BOOL;   // 故障标志
    iFaultState : INT;   // 故障状态
END_VAR
    IF bFault THEN
        FC_StateNextOnError := iFaultState;
    ELSE
        FC_StateNextOnError := iCurState;
    END_IF;
END_FUNCTION
