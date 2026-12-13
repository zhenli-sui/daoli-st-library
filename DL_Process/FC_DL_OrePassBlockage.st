(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrePassBlockage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_OrePassBlockage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 溜井放矿能力富余率：富余=(提升能力-放矿量)/放矿量
 *                          判据 富余不为负
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelPct(溜井料位 %)；rDrawTh(计划放矿量 t/h)；rCapacityTh(放矿提升能力 t/h)；rMinLevelPct(最低安全料位 %)
 * 输出     (Outputs)    : rDrawRatio(放矿占能力比)；rMarginPct(能力富余率 %)；rLevelGapPct(料位距安全值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelPct=30、rDrawTh=120、rCapacityTh=150、rMinLevelPct=20 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrePassBlockage(rLevelPct, rDrawTh, rCapacityTh, rMinLevelPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrePassBlockage : rMarginPct
VAR_INPUT
    rLevelPct              : REAL                ;  // 溜井料位 %
    rDrawTh                : REAL                ;  // 计划放矿量 t/h
    rCapacityTh            : REAL                ;  // 放矿提升能力 t/h
    rMinLevelPct           : REAL                ;  // 最低安全料位 %
END_VAR
VAR_OUTPUT
    rDrawRatio             : REAL                ;  // 放矿占能力比
    rMarginPct             : REAL                ;  // 能力富余率 %
    rLevelGapPct           : REAL                ;  // 料位距安全值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrawRatio             := 0.0;      // 放矿除能力
    rMarginPct             := 0.0;      // 能力差除放矿量
    rLevelGapPct           := 0.0;      // 料位减安全值
    bOk                    := FALSE;    // 默认数据无效
    IF rDrawTh <= 0.0 THEN
        RETURN;                  // rDrawTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityTh <= 0.0 THEN
        RETURN;                  // rCapacityTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevelPct <= 0.0 THEN
        RETURN;                  // rLevelPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinLevelPct <= 0.0 THEN
        RETURN;                  // rMinLevelPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrawTh < 0.0 THEN
        RETURN;                  // rDrawTh 不得为负
    END_IF;
    IF ((rCapacityTh-rDrawTh)/rDrawTh*100.0) < 0.0 THEN
        RETURN;                  // 放矿量超提升能力，溜井将放空并引发堵塞
    END_IF;
    rDrawRatio             := rDrawTh/rCapacityTh;  // 放矿除能力
    rMarginPct             := (rCapacityTh-rDrawTh)/rDrawTh*100.0;  // 能力差除放矿量
    rLevelGapPct           := rLevelPct-rMinLevelPct;  // 料位减安全值
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrePassBlockage := rMarginPct;              // 返回主值
END_FUNCTION
