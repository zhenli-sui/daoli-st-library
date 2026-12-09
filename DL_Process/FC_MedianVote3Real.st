(*==============================================================================
 * 组件名称 (Component)  : FC_MedianVote3Real
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   三冗余模拟量中值表决；单路偏离时中值不受影响，是最简容错方式。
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
// 计算口径 / formula: 三路模拟量取中值（天然剔除单路故障）
// 调用示例 / usage:
//   REAL := FC_MedianVote3Real(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_MedianVote3Real : REAL
VAR_INPUT
    rA : REAL;   // 通道 A
    rB : REAL;   // 通道 B
    rC : REAL;   // 通道 C
END_VAR
VAR
    rT : REAL;
END_VAR
    IF rA > rB THEN rT := rA; rA := rB; rB := rT; END_IF;
    IF rB > rC THEN rT := rB; rB := rC; rC := rT; END_IF;
    IF rA > rB THEN rT := rA; rA := rB; rB := rT; END_IF;
    FC_MedianVote3Real := rB;
END_FUNCTION
