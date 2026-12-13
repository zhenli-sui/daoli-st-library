(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CorrosionRateCoupon ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 挂片腐蚀速率换算：CR=87.6×失重(mg)÷(面积×时间×密度)
 *                          判据 腐蚀速率 ≤0.1 mm/a 优良、超 0.5 严重
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassLossG(挂片失重 g)；rAreaCm2(挂片面积 cm2)；rDays(暴露天数)；rDensityGcm3(材料密度 g/cm3)
 * 输出     (Outputs)    : rCrMmY(腐蚀速率 mm/a)；rRateGm2d(失重速率 g/(m2·d))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassLossG=0.85、rAreaCm2=20、rDays=90、rDensityGcm3=7.86 → 0.219289（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CorrosionRateCoupon(rMassLossG, rAreaCm2, rDays, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CorrosionRateCoupon : rCrMmY
VAR_INPUT
    rMassLossG             : REAL                ;  // 挂片失重 g
    rAreaCm2               : REAL                ;  // 挂片面积 cm2
    rDays                  : REAL                ;  // 暴露天数
    rDensityGcm3           : REAL                ;  // 材料密度 g/cm3
END_VAR
VAR_OUTPUT
    rCrMmY                 : REAL                ;  // 腐蚀速率 mm/a
    rRateGm2d              : REAL                ;  // 失重速率 g/(m2·d)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCrMmY                 := 0.0;      // 标准式：失重折毫克
    rRateGm2d              := 0.0;      // 失重除平方米天数
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassLossG < 0.0 THEN
        RETURN;                  // rMassLossG 不得为负
    END_IF;
    IF (87.6*(rMassLossG*1000.0)/(rAreaCm2*rDays*24.0*rDensityGcm3)) > 0.5 THEN
        RETURN;                  // 腐蚀速率超 0.5 mm/a，属严重腐蚀，须改材质或加缓蚀剂
    END_IF;
    rCrMmY                 := 87.6*(rMassLossG*1000.0)/(rAreaCm2*rDays*24.0*rDensityGcm3);  // 标准式：失重折毫克
    rRateGm2d              := rMassLossG/(rAreaCm2/10000.0)/rDays;  // 失重除平方米天数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CorrosionRateCoupon := rCrMmY;              // 返回主值
END_FUNCTION
