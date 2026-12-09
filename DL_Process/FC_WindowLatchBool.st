(*==============================================================================
 * 组件名称 (Component)  : FC_WindowLatchBool
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   区间状态保持判断；边界处用开/闭区间差分避免在阈值上反复抖动。调用方须自持上周期状态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVal           : REAL                   输入值
//   rLow           : REAL                   区间下限
//   rHigh          : REAL                   区间上限
//   bPrevInside    : BOOL                   上周期是否在区间内
// 计算口径 / formula: 已在区间内：闭区间判定；未在区间内：开区间判定（防边界抖动）
// 调用示例 / usage:
//   bOk := FC_WindowLatchBool(1.0, 1.0, 1.0, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_WindowLatchBool : BOOL
VAR_INPUT
    rVal : REAL;   // 输入值
    rLow : REAL;   // 区间下限
    rHigh : REAL;   // 区间上限
    bPrevInside : BOOL;   // 上周期是否在区间内
END_VAR
    IF bPrevInside THEN
        FC_WindowLatchBool := (rVal >= rLow) AND (rVal <= rHigh);
    ELSE
        FC_WindowLatchBool := (rVal > rLow) AND (rVal < rHigh);
    END_IF;
END_FUNCTION
