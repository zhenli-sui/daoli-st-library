(*==============================================================================
 * 组件名称 (Component)  : FC_SlewRateLimitReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   单周期变化率限幅（速率限制器）；限幅量为负时不限幅。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rTarget        : REAL                   目标值
//   rPrevOut       : REAL                   上周期输出
//   rMaxDeltaPerCycle : REAL                   单周期最大变化量（非负）
// 计算口径 / formula: SLEW = clamp(target, prev-dmax, prev+dmax)
// 调用示例 / usage:
//   rRet := FC_SlewRateLimitReal(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SlewRateLimitReal : REAL
VAR_INPUT
    rTarget : REAL;   // 目标值
    rPrevOut : REAL;   // 上周期输出
    rMaxDeltaPerCycle : REAL;   // 单周期最大变化量（非负）
END_VAR
    FC_SlewRateLimitReal := rTarget;
    IF rMaxDeltaPerCycle >= 0.0 THEN
        IF rTarget > rPrevOut + rMaxDeltaPerCycle THEN
            FC_SlewRateLimitReal := rPrevOut + rMaxDeltaPerCycle;
        ELSIF rTarget < rPrevOut - rMaxDeltaPerCycle THEN
            FC_SlewRateLimitReal := rPrevOut - rMaxDeltaPerCycle;
        END_IF;
    END_IF;
END_FUNCTION
