(*==============================================================================
 * 组件名称 (Component)  : FC_SpikeRejectStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   毛刺/野值剔除单步计算；连续拒绝达上限后强制接受新值，避免真实工况阶跃被永久判定为野值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rIn            : REAL                   本周期输入
//   rPrevValid     : REAL                   上一个被接受的合法值（件内更新）
//   rMaxJump       : REAL                   单周期最大允许跳变
//   iMaxRejectCnt  : INT                    最大连续拒绝次数
//   iRejectCnt     : INT                    当前连续拒绝计数（件内更新）
// 计算口径 / formula: 跳变超限则保持旧值并累加拒绝计数；连续拒绝达上限则强制接受（防真跳变被永久屏蔽）
// 调用示例 / usage:
//   REAL := FC_SpikeRejectStep(1.0, rPrevValid, 1.0, 1, iRejectCnt);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SpikeRejectStep : REAL
VAR_INPUT
    rIn : REAL;   // 本周期输入
    rMaxJump : REAL;   // 单周期最大允许跳变
    iMaxRejectCnt : INT;   // 最大连续拒绝次数
END_VAR
VAR_IN_OUT
    rPrevValid : REAL;   // 上一个被接受的合法值（件内更新）
    iRejectCnt : INT;   // 当前连续拒绝计数（件内更新）
END_VAR
    IF ABS(rIn - rPrevValid) <= rMaxJump THEN
        FC_SpikeRejectStep := rIn;
        rPrevValid := rIn;
        iRejectCnt := 0;
    ELSIF iRejectCnt >= iMaxRejectCnt THEN
        FC_SpikeRejectStep := rIn;
        rPrevValid := rIn;
        iRejectCnt := 0;
    ELSE
        FC_SpikeRejectStep := rPrevValid;
        iRejectCnt := iRejectCnt + 1;
    END_IF;
END_FUNCTION
