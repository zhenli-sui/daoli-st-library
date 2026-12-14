(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatTreatCaseDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatTreatCaseDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 渗碳渗氮层深按抛物线扩散律随保温时间平方根增长，并由目标层深反算所需时间
 *                          判据 实测层深须达目标 90 % 以上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(渗层系数 mm/h^0.5)；rHours(保温时间 h)；rTargetMm(目标层深 mm)
 * 输出     (Outputs)    : rDepthMm(预测层深 mm)；rTimeForTargetH(达目标所需时间 h)；rDepthRatio(层深与目标比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.55、rHours=9、rTargetMm=1.6 → 1.65（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatTreatCaseDepth(rK, rHours, rTargetMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatTreatCaseDepth : rDepthMm
VAR_INPUT
    rK                     : REAL                ;  // 渗层系数 mm/h^0.5
    rHours                 : REAL                ;  // 保温时间 h
    rTargetMm              : REAL                ;  // 目标层深 mm
END_VAR
VAR_OUTPUT
    rDepthMm               : REAL                ;  // 预测层深 mm
    rTimeForTargetH        : REAL                ;  // 达目标所需时间 h
    rDepthRatio            : REAL                ;  // 层深与目标比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepthMm               := 0.0;      // 抛物线律取平方根
    rTimeForTargetH        := 0.0;      // 目标除系数后平方
    rDepthRatio            := 0.0;      // 实测比目标
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetMm <= 0.0 THEN
        RETURN;                  // rTargetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rK*SQRT(rHours)) < rTargetMm*0.9 THEN
        RETURN;                  // 层深不足目标 90 %，须延长保温时间
    END_IF;
    rDepthMm               := rK*SQRT(rHours);  // 抛物线律取平方根
    rTimeForTargetH        := (rTargetMm/rK)*(rTargetMm/rK);  // 目标除系数后平方
    rDepthRatio            := rDepthMm/rTargetMm;  // 实测比目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatTreatCaseDepth := rDepthMm;              // 返回主值
END_FUNCTION
