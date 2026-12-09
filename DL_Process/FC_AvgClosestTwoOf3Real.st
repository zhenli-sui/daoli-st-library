(*==============================================================================
 * 组件名称 (Component)  : FC_AvgClosestTwoOf3Real
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   三路取最接近两路均值并报分歧；bDisagree 表示 A 与 B、C 都拉开距离，即 A 为离群通道。分歧判据为几何条件，
 *   非阈值制式。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rA             : REAL                   通道 A
//   rB             : REAL                   通道 B
//   rC             : REAL                   通道 C
//   bDisagree      : BOOL                   TRUE=三路分歧超差
// 计算口径 / formula: 取差值最小的两路求均值；A 同时远离 B、C 时判分歧
// 调用示例 / usage:
//   REAL := FC_AvgClosestTwoOf3Real(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AvgClosestTwoOf3Real : REAL
VAR_INPUT
    rA : REAL;   // 通道 A
    rB : REAL;   // 通道 B
    rC : REAL;   // 通道 C
END_VAR
VAR_OUTPUT
    bDisagree : BOOL;   // TRUE=三路分歧超差
END_VAR
VAR
    rAB : REAL;
    rAC : REAL;
    rBC : REAL;
END_VAR
    rAB := ABS(rA - rB);
    rAC := ABS(rA - rC);
    rBC := ABS(rB - rC);
    bDisagree := (rAB > rAC) AND (rBC > rAC) AND (rAB > rBC)
                 AND (rAB > 0.0) AND (rBC > 0.0) AND (rAC > 0.0);
    IF (rAB <= rAC) AND (rAB <= rBC) THEN
        FC_AvgClosestTwoOf3Real := (rA + rB) * 0.5;
    ELSIF rAC <= rBC THEN
        FC_AvgClosestTwoOf3Real := (rA + rC) * 0.5;
    ELSE
        FC_AvgClosestTwoOf3Real := (rB + rC) * 0.5;
    END_IF;
END_FUNCTION
