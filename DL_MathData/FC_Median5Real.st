(*==============================================================================
 * 组件名称 (Component)  : FC_Median5Real
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   5 点快速中值滤波；固定 9 次比较交换网络，无循环无数组，扫描周期确定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rA             : REAL                   样本 A
//   rB             : REAL                   样本 B
//   rC             : REAL                   样本 C
//   rD             : REAL                   样本 D
//   rE             : REAL                   样本 E
// 计算口径 / formula: 9 次比较交换网络后取中位
// 调用示例 / usage:
//   REAL := FC_Median5Real(1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_Median5Real : REAL
VAR_INPUT
    rA : REAL;   // 样本 A
    rB : REAL;   // 样本 B
    rC : REAL;   // 样本 C
    rD : REAL;   // 样本 D
    rE : REAL;   // 样本 E
END_VAR
VAR
    rT : REAL;
END_VAR
    IF rA > rB THEN rT := rA; rA := rB; rB := rT; END_IF;
    IF rD > rE THEN rT := rD; rD := rE; rE := rT; END_IF;
    IF rA > rC THEN rT := rA; rA := rC; rC := rT; END_IF;
    IF rB > rC THEN rT := rB; rB := rC; rC := rT; END_IF;
    IF rA > rD THEN rT := rA; rA := rD; rD := rT; END_IF;
    IF rC > rD THEN rT := rC; rC := rD; rD := rT; END_IF;
    IF rB > rE THEN rT := rB; rB := rE; rE := rT; END_IF;
    IF rB > rC THEN rT := rB; rB := rC; rC := rT; END_IF;
    IF rD > rE THEN rT := rD; rD := rE; rE := rT; END_IF;
    FC_Median5Real := rC;
END_FUNCTION
