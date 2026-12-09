(*==============================================================================
 * 组件名称 (Component)  : FC_TFlipFlopStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   T 触发器单步；件内回写上周期时钟与输出。用于单按钮启停这类交替逻辑。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bT             : BOOL                   翻转使能
//   bClk           : BOOL                   时钟
//   bRst           : BOOL                   异步复位
//   bPrevClk       : BOOL                   上周期时钟（件内更新）
//   bQ             : BOOL                   输出（件内更新）
// 计算口径 / formula: 复位优先；时钟上升沿且 T 为真则翻转
// 调用示例 / usage:
//   bOk := FC_TFlipFlopStep(TRUE, TRUE, TRUE, bPrevClk, bQ);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_TFlipFlopStep : BOOL
VAR_INPUT
    bT : BOOL;   // 翻转使能
    bClk : BOOL;   // 时钟
    bRst : BOOL;   // 异步复位
END_VAR
VAR_IN_OUT
    bPrevClk : BOOL;   // 上周期时钟（件内更新）
    bQ : BOOL;   // 输出（件内更新）
END_VAR
    IF bRst THEN
        bQ := FALSE;
    ELSIF bClk AND (NOT bPrevClk) AND bT THEN
        bQ := NOT bQ;
    END_IF;
    bPrevClk := bClk;
    FC_TFlipFlopStep := bQ;
END_FUNCTION
