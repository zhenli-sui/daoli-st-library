(*==============================================================================
 * 组件名称 (Component)  : FC_InverseLerpReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   反线性插值，求 rVal 在 [rA, rB] 中的比例；区间退化时返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rA             : REAL                   区间起点
//   rB             : REAL                   区间终点
//   rVal           : REAL                   待求比例的值
// 计算口径 / formula: INVLERP = (v-A)/(B-A)；区间退化返回 0
// 调用示例 / usage:
//   rRet := FC_InverseLerpReal(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_InverseLerpReal : REAL
VAR_INPUT
    rA : REAL;   // 区间起点
    rB : REAL;   // 区间终点
    rVal : REAL;   // 待求比例的值
END_VAR
    IF ABS(rB - rA) < 1.0E-9 THEN
        FC_InverseLerpReal := 0.0;
    ELSE
        FC_InverseLerpReal := (rVal - rA) / (rB - rA);
    END_IF;
END_FUNCTION
