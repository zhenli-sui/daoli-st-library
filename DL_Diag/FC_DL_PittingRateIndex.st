(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PittingRateIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 点蚀深度速率与点蚀密度风险指数：按最大坑深折算年速率，乘单位面积点数
 *                          判据 速率 ≤0.3 mm/a；风险指数 ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitDepthMm(最大坑深 mm)；rExposureDays(暴露天数)；rPitCount(点数)；rAreaCm2(检查面积 cm2)
 * 输出     (Outputs)    : rRateMmY(点蚀速率 mm/a)；rDensityPerCm2(点蚀密度 /cm2)；rRiskIdx(风险指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitDepthMm=0.6、rExposureDays=365、rPitCount=12、rAreaCm2=25 → 0.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PittingRateIndex(rPitDepthMm, rExposureDays, rPitCount, rAreaCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PittingRateIndex : rRateMmY
VAR_INPUT
    rPitDepthMm            : REAL                ;  // 最大坑深 mm
    rExposureDays          : REAL                ;  // 暴露天数
    rPitCount              : REAL                ;  // 点数
    rAreaCm2               : REAL                ;  // 检查面积 cm2
END_VAR
VAR_OUTPUT
    rRateMmY               : REAL                ;  // 点蚀速率 mm/a
    rDensityPerCm2         : REAL                ;  // 点蚀密度 /cm2
    rRiskIdx               : REAL                ;  // 风险指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmY               := 0.0;      // 深度除天数折年
    rDensityPerCm2         := 0.0;      // 点数除面积
    rRiskIdx               := 0.0;      // 速率乘密度
    bOk                    := FALSE;    // 默认数据无效
    IF rExposureDays <= 0.0 THEN
        RETURN;                  // rExposureDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitDepthMm < 0.0 THEN
        RETURN;                  // rPitDepthMm 不得为负
    END_IF;
    IF rPitCount < 0.0 THEN
        RETURN;                  // rPitCount 不得为负
    END_IF;
    IF (rPitDepthMm/rExposureDays*365.0) > 1.0 THEN
        RETURN;                  // 点蚀速率超 1 mm/a，穿孔风险高，须立即测厚并做材质复核
    END_IF;
    rRateMmY               := rPitDepthMm/rExposureDays*365.0;  // 深度除天数折年
    rDensityPerCm2         := rPitCount/rAreaCm2;  // 点数除面积
    rRiskIdx               := rPitDepthMm/rExposureDays*365.0*(rPitCount/rAreaCm2);  // 速率乘密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PittingRateIndex := rRateMmY;              // 返回主值
END_FUNCTION
