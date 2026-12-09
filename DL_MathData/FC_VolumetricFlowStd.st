(*==============================================================================
 * 组件名称 (Component)  : FC_VolumetricFlowStd
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   工况体积流量折算标况流量（理想气体状态方程）；温度须为绝对温度 K。压力或温度为 0 返回 0.0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rActualFlow    : REAL                   工况体积流量
//   rPressAbsBar   : REAL                   工况绝对压力 bar
//   rTempK         : REAL                   工况绝对温度 K
//   rStdPressBar   : REAL                   标况绝对压力 bar
//   rStdTempK      : REAL                   标况绝对温度 K
// 计算口径 / formula: Qstd = Qact * (Pact/Pstd) * (Tstd/Tact)
// 调用示例 / usage:
//   REAL := FC_VolumetricFlowStd(1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_VolumetricFlowStd : REAL
VAR_INPUT
    rActualFlow : REAL;   // 工况体积流量
    rPressAbsBar : REAL;   // 工况绝对压力 bar
    rTempK : REAL;   // 工况绝对温度 K
    rStdPressBar : REAL;   // 标况绝对压力 bar
    rStdTempK : REAL;   // 标况绝对温度 K
END_VAR
    IF (ABS(rPressAbsBar) < 1.0E-9) OR (ABS(rTempK) < 1.0E-9) THEN
        FC_VolumetricFlowStd := 0.0;
    ELSE
        FC_VolumetricFlowStd := rActualFlow * (rPressAbsBar / rStdPressBar) * (rStdTempK / rTempK);
    END_IF;
END_FUNCTION
