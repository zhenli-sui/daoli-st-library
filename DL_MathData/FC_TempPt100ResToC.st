(*==============================================================================
 * 组件名称 (Component)  : FC_TempPt100ResToC
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   PT100 阻值近似换算摄氏温度；负温区用二次拟合，正温区用 0.385 Ω/℃ 线性。阻值超出 -200~850 ℃ 对应
 *   范围时钳位到端点。精度为工程近似，高精度场合请用查表件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rOhm           : REAL                   PT100 实测阻值 Ω
// 计算口径 / formula: T<0: 二次拟合 R0=100; T>=0: 线性 0.385 Ω/℃
// 调用示例 / usage:
//   REAL := FC_TempPt100ResToC(1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_TempPt100ResToC : REAL
VAR_INPUT
    rOhm : REAL;   // PT100 实测阻值 Ω
END_VAR
    IF rOhm < 18.52 THEN
        FC_TempPt100ResToC := -200.0;
    ELSIF rOhm > 390.48 THEN
        FC_TempPt100ResToC := 850.0;
    ELSIF rOhm < 100.0 THEN
        FC_TempPt100ResToC := -242.02 + 2.2228 * rOhm + 0.0025855 * rOhm * rOhm;
    ELSE
        FC_TempPt100ResToC := (rOhm - 100.0) / 0.385;
    END_IF;
END_FUNCTION
