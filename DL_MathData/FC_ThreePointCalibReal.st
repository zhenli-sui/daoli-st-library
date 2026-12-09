(*==============================================================================
 * 组件名称 (Component)  : FC_ThreePointCalibReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   三点分段线性标定换算；要求 X0<X1<X2，区间外取端点值（不外推）。段内两点重合返回上界工程量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rRaw           : REAL                   原始采样值
//   rX0            : REAL                   第 0 点原始值
//   rY0            : REAL                   第 0 点工程量
//   rX1            : REAL                   第 1 点原始值
//   rY1            : REAL                   第 1 点工程量
//   rX2            : REAL                   第 2 点原始值
//   rY2            : REAL                   第 2 点工程量
// 计算口径 / formula: 三点分段线性；区间外钳位到端点工程量
// 调用示例 / usage:
//   REAL := FC_ThreePointCalibReal(1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ThreePointCalibReal : REAL
VAR_INPUT
    rRaw : REAL;   // 原始采样值
    rX0 : REAL;   // 第 0 点原始值
    rY0 : REAL;   // 第 0 点工程量
    rX1 : REAL;   // 第 1 点原始值
    rY1 : REAL;   // 第 1 点工程量
    rX2 : REAL;   // 第 2 点原始值
    rY2 : REAL;   // 第 2 点工程量
END_VAR
    IF rRaw <= rX0 THEN
        FC_ThreePointCalibReal := rY0;
    ELSIF rRaw <= rX1 THEN
        IF ABS(rX1 - rX0) < 1.0E-9 THEN
            FC_ThreePointCalibReal := rY1;
        ELSE
            FC_ThreePointCalibReal := rY0 + (rRaw - rX0) * (rY1 - rY0) / (rX1 - rX0);
        END_IF;
    ELSIF rRaw <= rX2 THEN
        IF ABS(rX2 - rX1) < 1.0E-9 THEN
            FC_ThreePointCalibReal := rY2;
        ELSE
            FC_ThreePointCalibReal := rY1 + (rRaw - rX1) * (rY2 - rY1) / (rX2 - rX1);
        END_IF;
    ELSE
        FC_ThreePointCalibReal := rY2;
    END_IF;
END_FUNCTION
