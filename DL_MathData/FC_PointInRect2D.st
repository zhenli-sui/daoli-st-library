(*==============================================================================
 * 组件名称 (Component)  : FC_PointInRect2D
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   判断二维点是否落在矩形框内（含边界）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rPx            : REAL                   点 X
//   rPy            : REAL                   点 Y
//   rMinX          : REAL                   矩形最小 X
//   rMinY          : REAL                   矩形最小 Y
//   rMaxX          : REAL                   矩形最大 X
//   rMaxY          : REAL                   矩形最大 Y
// 计算口径 / formula: INRECT = px IN [minX,maxX] AND py IN [minY,maxY]
// 调用示例 / usage:
//   bOk := FC_PointInRect2D(1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PointInRect2D : BOOL
VAR_INPUT
    rPx : REAL;   // 点 X
    rPy : REAL;   // 点 Y
    rMinX : REAL;   // 矩形最小 X
    rMinY : REAL;   // 矩形最小 Y
    rMaxX : REAL;   // 矩形最大 X
    rMaxY : REAL;   // 矩形最大 Y
END_VAR
    FC_PointInRect2D := (rPx >= rMinX) AND (rPx <= rMaxX) AND (rPy >= rMinY) AND (rPy <= rMaxY);
END_FUNCTION
