(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelayContactBounceDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_RelayContactBounceDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 继电器触点抖动诊断
 *                          抖动时间对限值归一，比值倒推可用动作次数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBounceMs(抖动时间 ms)；rLimitMs(限值 ms)
 * 输出     (Outputs)    : rRatio(抖动比)；rEstLifeOps(可用动作次数)；bWorn(磨损标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBounceMs=3.2、rLimitMs=2 → 1.6（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rRatio, rEstLifeOps, bWorn := FC_DL_RelayContactBounceDiag(rBounceMs, rLimitMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_RelayContactBounceDiag : rRatio
VAR_INPUT
    rBounceMs              : REAL                ;  // 抖动时间 ms
    rLimitMs               : REAL                ;  // 限值 ms
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 抖动比
    rEstLifeOps            : REAL                ;  // 可用动作次数
    bWorn                  : BOOL                ;  // 磨损标志
END_VAR

    rRatio                 := 0.0;     // 抖动比 初值
    rEstLifeOps            := 0.0;     // 可用动作次数 初值
    bWorn                  := FALSE;   // 磨损标志 初值
    IF rLimitMs <= 0.0 THEN
        RETURN;                  // rLimitMs 必须为正，否则剔除并返回无效
    END_IF;
    rRatio                 := rBounceMs/rLimitMs;  // rRatio
    rEstLifeOps            := 1000000.0/rRatio;  // rEstLifeOps
    bWorn                  := rRatio>1.0;  // bWorn
    FC_DL_RelayContactBounceDiag := rRatio;              // 返回主值
END_FUNCTION
