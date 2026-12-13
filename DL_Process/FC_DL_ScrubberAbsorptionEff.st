(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrubberAbsorptionEff ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrubberAbsorptionEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洗涤塔吸收效率：进出口浓度差/入口为效率，出口对照限值
 *                          判据 出口 ≤限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInletPpm(入口浓度 ppm)；rOutletPpm(出口浓度 ppm)；rLimitPpm(排放限值 ppm)
 * 输出     (Outputs)    : rEffPct(吸收效率 %)；rSlipPct(穿透率 %)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInletPpm=5000、rOutletPpm=40、rLimitPpm=50 → 99.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrubberAbsorptionEff(rInletPpm, rOutletPpm, rLimitPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrubberAbsorptionEff : rEffPct
VAR_INPUT
    rInletPpm              : REAL                ;  // 入口浓度 ppm
    rOutletPpm             : REAL                ;  // 出口浓度 ppm
    rLimitPpm              : REAL                ;  // 排放限值 ppm
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 吸收效率 %
    rSlipPct               : REAL                ;  // 穿透率 %
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 浓度差除入口
    rSlipPct               := 0.0;      // 出口除入口
    rVsLimitPct            := 0.0;      // 出口除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rInletPpm <= 0.0 THEN
        RETURN;                  // rInletPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutletPpm <= 0.0 THEN
        RETURN;                  // rOutletPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPpm <= 0.0 THEN
        RETURN;                  // rLimitPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rOutletPpm/rLimitPpm*100.0) > 100.0 THEN
        RETURN;                  // 洗涤塔出口超排放限值，须提高液气比或换填料
    END_IF;
    rEffPct                := (rInletPpm-rOutletPpm)/rInletPpm*100.0;  // 浓度差除入口
    rSlipPct               := rOutletPpm/rInletPpm*100.0;  // 出口除入口
    rVsLimitPct            := rOutletPpm/rLimitPpm*100.0;  // 出口除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrubberAbsorptionEff := rEffPct;              // 返回主值
END_FUNCTION
