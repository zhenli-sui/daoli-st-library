(*==============================================================================
 * 组件名称 (Component)  : FC_AccelTimeToVel
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   匀加减速达到目标速度所需时间；加速度非正时返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 LREAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   lrTargetVel    : LREAL                  目标速度
//   lrCurrentVel   : LREAL                  当前速度
//   lrAccel        : LREAL                  加速度（正值）
// 计算口径 / formula: T = |vTarget - vCurrent| / a
// 调用示例 / usage:
//   rRet := FC_AccelTimeToVel(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AccelTimeToVel : LREAL
VAR_INPUT
    lrTargetVel : LREAL;   // 目标速度
    lrCurrentVel : LREAL;   // 当前速度
    lrAccel : LREAL;   // 加速度（正值）
END_VAR
    IF lrAccel <= 0.0 THEN
        FC_AccelTimeToVel := 0.0;
    ELSE
        FC_AccelTimeToVel := ABS(lrTargetVel - lrCurrentVel) / lrAccel;
    END_IF;
END_FUNCTION
