(*==============================================================================
 * 组件名称 (Component)  : FC_LinearSensorCalib
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   两点标定传感器换算；两点原始值重合时返回 eng0（防除零）。钳位按 eng0<=eng1 假定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rRaw           : REAL                   原始采样值
//   rRaw0          : REAL                   标定点 0 原始值
//   rEng0          : REAL                   标定点 0 工程量
//   rRaw1          : REAL                   标定点 1 原始值
//   rEng1          : REAL                   标定点 1 工程量
//   bClamp         : BOOL                   TRUE=钳位到工程量区间
// 计算口径 / formula: CAL = eng0 + (raw-raw0)*(eng1-eng0)/(raw1-raw0)
// 调用示例 / usage:
//   REAL := FC_LinearSensorCalib(1.0, 1.0, 1.0, 1.0, 1.0, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_LinearSensorCalib : REAL
VAR_INPUT
    rRaw : REAL;   // 原始采样值
    rRaw0 : REAL;   // 标定点 0 原始值
    rEng0 : REAL;   // 标定点 0 工程量
    rRaw1 : REAL;   // 标定点 1 原始值
    rEng1 : REAL;   // 标定点 1 工程量
    bClamp : BOOL;   // TRUE=钳位到工程量区间
END_VAR
    IF ABS(rRaw1 - rRaw0) < 1.0E-9 THEN
        FC_LinearSensorCalib := rEng0;
    ELSE
        FC_LinearSensorCalib := rEng0 + (rRaw - rRaw0) * (rEng1 - rEng0) / (rRaw1 - rRaw0);
        IF bClamp THEN
            IF FC_LinearSensorCalib < rEng0 THEN
                FC_LinearSensorCalib := rEng0;
            ELSIF FC_LinearSensorCalib > rEng1 THEN
                FC_LinearSensorCalib := rEng1;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
