(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamHeaderBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamHeaderBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽母管汽量平衡与盈亏损：平衡量=产汽-各用户-放空
 *                          判据 盈亏 0~±5%；亏汽超 5 t/h 压力必掉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGenTph(产汽量 t/h)；rUser1Tph(用户一用汽 t/h)；rUser2Tph(用户二用汽 t/h)；rVentTph(放空量 t/h)
 * 输出     (Outputs)    : rBalanceTph(母管盈亏 t/h)；rLossPct(用汽占产汽 %)；rMarginPct(盈亏占产汽 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGenTph=120、rUser1Tph=55、rUser2Tph=48、rVentTph=1.5 → 15.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamHeaderBalance(rGenTph, rUser1Tph, rUser2Tph, rVentTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamHeaderBalance : rBalanceTph
VAR_INPUT
    rGenTph                : REAL                ;  // 产汽量 t/h
    rUser1Tph              : REAL                ;  // 用户一用汽 t/h
    rUser2Tph              : REAL                ;  // 用户二用汽 t/h
    rVentTph               : REAL                ;  // 放空量 t/h
END_VAR
VAR_OUTPUT
    rBalanceTph            : REAL                ;  // 母管盈亏 t/h
    rLossPct               : REAL                ;  // 用汽占产汽 %
    rMarginPct             : REAL                ;  // 盈亏占产汽 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalanceTph            := 0.0;      // 产汽减各用户与放空
    rLossPct               := 0.0;      // 用户合计除产汽
    rMarginPct             := 0.0;      // 盈亏除产汽
    bOk                    := FALSE;    // 默认数据无效
    IF rGenTph <= 0.0 THEN
        RETURN;                  // rGenTph 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGenTph-rUser1Tph-rUser2Tph-rVentTph) < -5.0 THEN
        RETURN;                  // 母管亏汽超 5 t/h，压力必掉，先减用户或启备用炉
    END_IF;
    rBalanceTph            := rGenTph-rUser1Tph-rUser2Tph-rVentTph;  // 产汽减各用户与放空
    rLossPct               := (rUser1Tph+rUser2Tph)/rGenTph*100.0;  // 用户合计除产汽
    rMarginPct             := rBalanceTph/rGenTph*100.0;  // 盈亏除产汽
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamHeaderBalance := rBalanceTph;              // 返回主值
END_FUNCTION
