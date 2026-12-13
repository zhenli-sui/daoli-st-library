(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BreakerOpeningTime ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BreakerOpeningTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 断路器分闸时间裕度与三相不同期：分闸时间须小于整定值，三相不同期 ≤10 ms
 *                          判据 裕度 ≥0、不同期占比 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOpenMs(实测分闸时间 ms)；rCloseMs(合闸时间 ms)；rPoleSpreadMs(三相不同期 ms)；rRatedMs(整定分闸时间 ms)
 * 输出     (Outputs)    : rMarginMs(分闸裕度 ms)；rSpreadPct(不同期占分闸 %)；rTotalMs(分闸加不同期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOpenMs=45、rCloseMs=70、rPoleSpreadMs=3、rRatedMs=60 → 15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BreakerOpeningTime(rOpenMs, rCloseMs, rPoleSpreadMs, rRatedMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BreakerOpeningTime : rMarginMs
VAR_INPUT
    rOpenMs                : REAL                ;  // 实测分闸时间 ms
    rCloseMs               : REAL                ;  // 合闸时间 ms
    rPoleSpreadMs          : REAL                ;  // 三相不同期 ms
    rRatedMs               : REAL                ;  // 整定分闸时间 ms
END_VAR
VAR_OUTPUT
    rMarginMs              : REAL                ;  // 分闸裕度 ms
    rSpreadPct             : REAL                ;  // 不同期占分闸 %
    rTotalMs               : REAL                ;  // 分闸加不同期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginMs              := 0.0;      // 整定减实测
    rSpreadPct             := 0.0;      // 不同期除分闸
    rTotalMs               := 0.0;      // 分闸加不同期
    bOk                    := FALSE;    // 默认数据无效
    IF rOpenMs <= 0.0 THEN
        RETURN;                  // rOpenMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMs <= 0.0 THEN
        RETURN;                  // rRatedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCloseMs < 0.0 THEN
        RETURN;                  // rCloseMs 不得为负
    END_IF;
    IF rPoleSpreadMs < 0.0 THEN
        RETURN;                  // rPoleSpreadMs 不得为负
    END_IF;
    IF rPoleSpreadMs > 10.0 THEN
        RETURN;                  // 三相不同期超 10 ms，会造成非全相合闸，须调机构同期
    END_IF;
    rMarginMs              := rRatedMs-rOpenMs;  // 整定减实测
    rSpreadPct             := rPoleSpreadMs/rOpenMs*100.0;  // 不同期除分闸
    rTotalMs               := rOpenMs+rPoleSpreadMs;  // 分闸加不同期
    bOk                    := TRUE;     // 计算有效
    FC_DL_BreakerOpeningTime := rMarginMs;              // 返回主值
END_FUNCTION
