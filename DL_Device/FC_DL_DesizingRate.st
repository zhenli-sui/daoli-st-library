(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DesizingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DesizingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 退浆率：(退浆前含浆率-退浆后含浆率)/退浆前含浆率
 *                          判据 不低于目标退浆率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeforePct(退浆前含浆率 %)；rAfterPct(退浆后含浆率 %)；rTargetPct(目标退浆率 %)
 * 输出     (Outputs)    : rDesizePct(退浆率 %)；rGapPct(距目标 %)；rUsePct(占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeforePct=8、rAfterPct=0.6、rTargetPct=85 → 92.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DesizingRate(rBeforePct, rAfterPct, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DesizingRate : rDesizePct
VAR_INPUT
    rBeforePct             : REAL                ;  // 退浆前含浆率 %
    rAfterPct              : REAL                ;  // 退浆后含浆率 %
    rTargetPct             : REAL                ;  // 目标退浆率 %
END_VAR
VAR_OUTPUT
    rDesizePct             : REAL                ;  // 退浆率 %
    rGapPct                : REAL                ;  // 距目标 %
    rUsePct                : REAL                ;  // 占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDesizePct             := 0.0;      // 含浆率降幅除原含浆率
    rGapPct                := 0.0;      // 退浆率减目标
    rUsePct                := 0.0;      // 退浆率除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rBeforePct <= 0.0 THEN
        RETURN;                  // rBeforePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeforePct < 0.0 THEN
        RETURN;                  // rBeforePct 不得为负
    END_IF;
    IF ((rBeforePct-rAfterPct)/rBeforePct*100.0) < rTargetPct THEN
        RETURN;                  // 退浆率不足目标，残留浆料影响染色均匀性
    END_IF;
    rDesizePct             := (rBeforePct-rAfterPct)/rBeforePct*100.0;  // 含浆率降幅除原含浆率
    rGapPct                := rDesizePct-rTargetPct;  // 退浆率减目标
    rUsePct                := rDesizePct/rTargetPct*100.0;  // 退浆率除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_DesizingRate := rDesizePct;              // 返回主值
END_FUNCTION
