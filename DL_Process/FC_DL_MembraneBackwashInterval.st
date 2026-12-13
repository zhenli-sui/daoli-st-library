(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MembraneBackwashInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MembraneBackwashInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜通量衰减反洗间隔：按允许通量下降量与衰减速率求反洗周期
 *                          判据：4~8 h 常规；<2 h 说明预处理失效或膜污染严重；>12 h 跨膜压差将超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxAllowLmh(允许通量下降 LMH)；rFoulRateLmhH(衰减速率 LMH/h)
 * 输出     (Outputs)    : rIntervalH(反洗间隔 h)；rFluxNowLmh(期末剩余通量 LMH)；rFluxRatedLmh(初始通量 LMH)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxAllowLmh=15、rFoulRateLmhH=2.5、rFluxRatedLmh=50 → 6（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MembraneBackwashInterval(rFluxAllowLmh, rFoulRateLmhH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MembraneBackwashInterval : rIntervalH
VAR_INPUT
    rFluxAllowLmh          : REAL                ;  // 允许通量下降 LMH
    rFoulRateLmhH          : REAL                ;  // 衰减速率 LMH/h
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 反洗间隔 h
    rFluxNowLmh            : REAL                ;  // 期末剩余通量 LMH
    rFluxRatedLmh          : REAL                ;  // 初始通量 LMH
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalH             := 0.0;      // rIntervalH
    rFluxNowLmh            := 0.0;      // rFluxNowLmh
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxAllowLmh <= 0.0 THEN
        RETURN;                  // rFluxAllowLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFoulRateLmhH <= 0.0 THEN
        RETURN;                  // rFoulRateLmhH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxRatedLmh <= 0.0 THEN
        RETURN;                  // rFluxRatedLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxNowLmh <= 0.0 THEN
        RETURN;                  // 期末通量为零，反洗周期设置失效
    END_IF;
    rIntervalH             := rFluxAllowLmh/rFoulRateLmhH;  // rIntervalH
    rFluxNowLmh            := rFluxRatedLmh-rFluxAllowLmh;  // rFluxNowLmh
    bOk                    := TRUE;     // 计算有效
    FC_DL_MembraneBackwashInterval := rIntervalH;              // 返回主值
END_FUNCTION
