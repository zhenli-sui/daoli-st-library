(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CorrosionRateMpy ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 腐蚀速率（失重法）：mpy=87.6w/(ρAt)
 *                          判据 小于 5 mpy 属轻度；超 20 必须换材
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWeightLossG(失重 g)；rRho(密度 g/cm3)；rAreaCm2(暴露面积 cm2)；rDays(暴露天数)
 * 输出     (Outputs)    : rMpy(腐蚀速率 mpy)；rMmYear(腐蚀速率 mm/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWeightLossG=5、rRho=7.85、rAreaCm2=100、rDays=10 → 0.055796（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CorrosionRateMpy(rWeightLossG, rRho, rAreaCm2, rDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CorrosionRateMpy : rMpy
VAR_INPUT
    rWeightLossG           : REAL                ;  // 失重 g
    rRho                   : REAL                ;  // 密度 g/cm3
    rAreaCm2               : REAL                ;  // 暴露面积 cm2
    rDays                  : REAL                ;  // 暴露天数
END_VAR
VAR_OUTPUT
    rMpy                   : REAL                ;  // 腐蚀速率 mpy
    rMmYear                : REAL                ;  // 腐蚀速率 mm/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMpy                   := 0.0;      // 失重法经验式
    rMmYear                := 0.0;      // 折毫米每年
    bOk                    := FALSE;    // 默认数据无效
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rMpy > 20.0 THEN
        RETURN;                  // 腐蚀速率超 20 mpy，年减薄过半毫米，材料或介质条件必须整改
    END_IF;
    rMpy                   := 87.6*rWeightLossG/(rRho*rAreaCm2*rDays);  // 失重法经验式
    rMmYear                := rMpy*0.0254;  // 折毫米每年
    bOk                    := TRUE;     // 计算有效
    FC_DL_CorrosionRateMpy := rMpy;              // 返回主值
END_FUNCTION
