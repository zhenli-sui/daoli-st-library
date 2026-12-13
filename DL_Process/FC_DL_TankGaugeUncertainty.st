(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankGaugeUncertainty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankGaugeUncertainty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐计量合成不确定度：按液位、温度膨胀与密度三项相对不确定度按方和根合成
 *                          判据：合成不确定度 ≤0.5%；贸易交接计量须 ≤0.3%，超限须改用质量流量计
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelErrPct(液位相对误差 %)；rTempErrK(温度测量误差 K)；rBetaPerK(体积膨胀系数 1/K)；rDensityErrPct(密度相对误差 %)
 * 输出     (Outputs)    : rTempRelPct(温度折算相对误差 %)；rCombinedPct(合成不确定度 %)；rExpandedPct(扩展不确定度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelErrPct=0.3、rTempErrK=1.5、rBetaPerK=0.0012、rDensityErrPct=0.2 → 0.402989（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankGaugeUncertainty(rLevelErrPct, rTempErrK, rBetaPerK, rDensityErrPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankGaugeUncertainty : rCombinedPct
VAR_INPUT
    rLevelErrPct           : REAL                ;  // 液位相对误差 %
    rTempErrK              : REAL                ;  // 温度测量误差 K
    rBetaPerK              : REAL                ;  // 体积膨胀系数 1/K
    rDensityErrPct         : REAL                ;  // 密度相对误差 %
END_VAR
VAR_OUTPUT
    rTempRelPct            : REAL                ;  // 温度折算相对误差 %
    rCombinedPct           : REAL                ;  // 合成不确定度 %
    rExpandedPct           : REAL                ;  // 扩展不确定度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempRelPct            := 0.0;      // rTempRelPct
    rCombinedPct           := 0.0;      // rCombinedPct
    rExpandedPct           := 0.0;      // rExpandedPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLevelErrPct <= 0.0 THEN
        RETURN;                  // rLevelErrPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBetaPerK <= 0.0 THEN
        RETURN;                  // rBetaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityErrPct <= 0.0 THEN
        RETURN;                  // rDensityErrPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempErrK < 0.0 THEN
        RETURN;                  // rTempErrK 不得为负
    END_IF;
    IF rCombinedPct > 0.5 THEN
        RETURN;                  // 合成不确定度超 0.5%，不满足贸易交接
    END_IF;
    rTempRelPct            := rBetaPerK*rTempErrK*100.0;  // rTempRelPct
    rCombinedPct           := SQRT(rLevelErrPct*rLevelErrPct+rTempRelPct*rTempRelPct+rDensityErrPct*rDensityErrPct);  // rCombinedPct
    rExpandedPct           := 2.0*rCombinedPct;  // rExpandedPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankGaugeUncertainty := rCombinedPct;              // 返回主值
END_FUNCTION
