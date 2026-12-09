(*==============================================================================
 * 组件名称 (Component)  : FC_SmootherstepReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   五次平滑阶跃插值；一阶与二阶导数在端点均为零。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rEdge0         : REAL                   下边界
//   rEdge1         : REAL                   上边界
//   rVal           : REAL                   输入值
// 计算口径 / formula: SMOOTHERSTEP = 6t^5 - 15t^4 + 10t^3
// 调用示例 / usage:
//   rRet := FC_SmootherstepReal(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SmootherstepReal : REAL
VAR_INPUT
    rEdge0 : REAL;   // 下边界
    rEdge1 : REAL;   // 上边界
    rVal : REAL;   // 输入值
END_VAR
VAR
    i : INT;
    rT : REAL;
END_VAR
    IF ABS(rEdge1 - rEdge0) < 1.0E-9 THEN
        FC_SmootherstepReal := 0.0;
    ELSIF rVal <= rEdge0 THEN
        FC_SmootherstepReal := 0.0;
    ELSIF rVal >= rEdge1 THEN
        FC_SmootherstepReal := 1.0;
    ELSE
        rT := (rVal - rEdge0) / (rEdge1 - rEdge0);
        FC_SmootherstepReal := rT * rT * rT * (rT * (rT * 6.0 - 15.0) + 10.0);
    END_IF;
END_FUNCTION
