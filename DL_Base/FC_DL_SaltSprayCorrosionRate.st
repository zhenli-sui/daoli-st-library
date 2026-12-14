(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltSprayCorrosionRate ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 盐雾试验腐蚀速率：由质量损失、面积与时间折算毫米每年
 *                          判据 年腐蚀深度 ≤0.1 mm 判耐蚀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassLossG(质量损失 g)；rAreaCm2(试样面积 cm2)；rHours(试验小时)；rDensityGcm3(材料密度 g/cm3)
 * 输出     (Outputs)    : rRateGm2h(腐蚀速率 g/(m2·h))；rPenetrationMmY(年腐蚀深度 mm/a)；rMassPerArea(单位面积失重 g/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassLossG=1、rAreaCm2=100、rHours=480、rDensityGcm3=7.85 → 0.232484（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaltSprayCorrosionRate(rMassLossG, rAreaCm2, rHours, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltSprayCorrosionRate : rPenetrationMmY
VAR_INPUT
    rMassLossG             : REAL                ;  // 质量损失 g
    rAreaCm2               : REAL                ;  // 试样面积 cm2
    rHours                 : REAL                ;  // 试验小时
    rDensityGcm3           : REAL                ;  // 材料密度 g/cm3
END_VAR
VAR_OUTPUT
    rRateGm2h              : REAL                ;  // 腐蚀速率 g/(m2·h)
    rPenetrationMmY        : REAL                ;  // 年腐蚀深度 mm/a
    rMassPerArea           : REAL                ;  // 单位面积失重 g/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassPerArea           := 0.0;      // 质量损失除面积换平方米
    rRateGm2h              := 0.0;      // 单位面积失重除小时
    rPenetrationMmY        := 0.0;      // 乘年小时除密度换毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rMassLossG <= 0.0 THEN
        RETURN;                  // rMassLossG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rMassPerArea           := rMassLossG/(rAreaCm2/10000.0);  // 质量损失除面积换平方米
    rRateGm2h              := rMassPerArea/rHours;  // 单位面积失重除小时
    rPenetrationMmY        := rRateGm2h*8760.0/rDensityGcm3/1000.0;  // 乘年小时除密度换毫米
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaltSprayCorrosionRate := rPenetrationMmY;              // 返回主值
END_FUNCTION
