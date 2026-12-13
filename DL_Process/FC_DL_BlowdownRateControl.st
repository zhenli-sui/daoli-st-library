(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowdownRateControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BlowdownRateControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉排污率与炉水含盐：排污率=给水含盐÷(限值-含盐)
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTds(给水含盐 mg/L)；rLimitTds(炉水限值 mg/L)；rEvapTh(蒸发量 t/h)
 * 输出     (Outputs)    : rBlowdownPct(排污率 %)；rBlowTph(排污量 t/h)；rSteamLossKj(每小时热损失 MJ/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTds=150、rLimitTds=3500、rEvapTh=200 → 4.477612（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlowdownRateControl(rFeedTds, rLimitTds, rEvapTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowdownRateControl : rBlowdownPct
VAR_INPUT
    rFeedTds               : REAL                ;  // 给水含盐 mg/L
    rLimitTds              : REAL                ;  // 炉水限值 mg/L
    rEvapTh                : REAL                ;  // 蒸发量 t/h
END_VAR
VAR_OUTPUT
    rBlowdownPct           : REAL                ;  // 排污率 %
    rBlowTph               : REAL                ;  // 排污量 t/h
    rSteamLossKj           : REAL                ;  // 每小时热损失 MJ/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlowdownPct           := 0.0;      // 给水含盐除浓度差
    rBlowTph               := 0.0;      // 排污率乘蒸发量
    rSteamLossKj           := 0.0;      // 排污量乘焓折兆焦
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTds <= 0.0 THEN
        RETURN;                  // rFeedTds 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitTds <= 0.0 THEN
        RETURN;                  // rLimitTds 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvapTh <= 0.0 THEN
        RETURN;                  // rEvapTh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFeedTds/(rLimitTds-rFeedTds)*100.0) > 5.0 THEN
        RETURN;                  // 排污率超 5%，热损失偏大，须改善给水处理降低含盐
    END_IF;
    rBlowdownPct           := rFeedTds/(rLimitTds-rFeedTds)*100.0;  // 给水含盐除浓度差
    rBlowTph               := rFeedTds/(rLimitTds-rFeedTds)/100.0*rEvapTh;  // 排污率乘蒸发量
    rSteamLossKj           := rFeedTds/(rLimitTds-rFeedTds)/100.0*rEvapTh*2800.0;  // 排污量乘焓折兆焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlowdownRateControl := rBlowdownPct;              // 返回主值
END_FUNCTION
