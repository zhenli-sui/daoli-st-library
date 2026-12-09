(*==============================================================================
 * 组件名称 (Component)  : FC_StackPushDint
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   定长 LIFO 压栈；件内回写栈顶。满栈或指针异常返回 FALSE 且不入栈。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   diVal          : DINT                   压栈值
//   aBuf           : ARRAY[0..63] OF DINT   栈缓冲
//   iCap           : INT                    容量 1..64
//   iTop           : INT                    栈顶指针（件内更新）
// 计算口径 / formula: 满栈拒绝；写入 aBuf[iTop] 后 top 加 1
// 调用示例 / usage:
//   bOk := FC_StackPushDint(1, aBuf, 1, iTop);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StackPushDint : BOOL
VAR_INPUT
    diVal : DINT;   // 压栈值
    iCap : INT;   // 容量 1..64
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..63] OF DINT;   // 栈缓冲
    iTop : INT;   // 栈顶指针（件内更新）
END_VAR
    IF (iCap < 1) OR (iCap > 64) OR (iTop >= iCap) OR (iTop < 0) THEN
        FC_StackPushDint := FALSE;
    ELSE
        aBuf[iTop] := diVal;
        iTop := iTop + 1;
        FC_StackPushDint := TRUE;
    END_IF;
END_FUNCTION
