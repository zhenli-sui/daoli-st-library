(*==============================================================================
 * 组件名称 (Component)  : FC_PidSettledCheck
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   持续处于容差带达标判断；件内回写累计时间。一旦偏差出带立即清零重计，不做衰减。采样周期由 REAL 秒转 TIME 毫秒累加
 *   。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rErr           : REAL                   当前偏差
//   rTolBand       : REAL                   容差带半宽
//   rTsSec         : REAL                   采样周期 s
//   tSettleReq     : TIME                   要求的持续时间
//   tSettleAcc     : TIME                   已持续时间（件内更新）
// 计算口径 / formula: 偏差在带内则累加时间，出带立即清零；累加达要求即达标
// 调用示例 / usage:
//   bOk := FC_PidSettledCheck(1.0, 1.0, 1.0, T#1S, tSettleAcc);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidSettledCheck : BOOL
VAR_INPUT
    rErr : REAL;   // 当前偏差
    rTolBand : REAL;   // 容差带半宽
    rTsSec : REAL;   // 采样周期 s
    tSettleReq : TIME;   // 要求的持续时间
END_VAR
VAR_IN_OUT
    tSettleAcc : TIME;   // 已持续时间（件内更新）
END_VAR
    IF ABS(rErr) <= rTolBand THEN
        IF rTsSec > 0.0 THEN
            tSettleAcc := tSettleAcc + DINT_TO_TIME(REAL_TO_DINT(rTsSec * 1000.0));
        END_IF;
    ELSE
        tSettleAcc := T#0ms;
    END_IF;
    FC_PidSettledCheck := tSettleAcc >= tSettleReq;
END_FUNCTION
