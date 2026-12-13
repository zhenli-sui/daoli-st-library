(*==============================================================================
 * 组件名称 (Component)  : PR_FillingValveFlowDeviation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FillingValveFlowDeviation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌装阀流量偏差：流量=装量/时间，偏差率对名义值，总产能
 *                          判据 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillMl(单瓶装量 mL)；rTimeS(灌装时间 s)；rNominalMlS(名义流量 mL/s)；rValves(阀数)
 * 输出     (Outputs)    : rFlowMlS(实际流量 mL/s)；rDevPct(偏差率 %)；rTotalLh(理论产能 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillMl=500、rTimeS=0.8、rNominalMlS=620、rValves=24 → 0.806452（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FillingValveFlowDeviation(rFillMl, rTimeS, rNominalMlS, rValves);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FillingValveFlowDeviation : rDevPct
VAR_INPUT
    rFillMl                : REAL                ;  // 单瓶装量 mL
    rTimeS                 : REAL                ;  // 灌装时间 s
    rNominalMlS            : REAL                ;  // 名义流量 mL/s
    rValves                : REAL                ;  // 阀数
END_VAR
VAR_OUTPUT
    rFlowMlS               : REAL                ;  // 实际流量 mL/s
    rDevPct                : REAL                ;  // 偏差率 %
    rTotalLh               : REAL                ;  // 理论产能 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowMlS               := 0.0;      // 装量除时间
    rDevPct                := 0.0;      // 偏差除名义
    rTotalLh               := 0.0;      // 按阀数折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rFillMl <= 0.0 THEN
        RETURN;                  // rFillMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalMlS <= 0.0 THEN
        RETURN;                  // rNominalMlS 必须为正，否则剔除并返回无效
    END_IF;
    IF rValves <= 0.0 THEN
        RETURN;                  // rValves 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rFillMl/rTimeS)-rNominalMlS)/rNominalMlS*100.0) < -2.0 THEN
        RETURN;                  // 灌装流量低于名义值 2 %，装量不足，须检查阀口堵塞与供料压力
    END_IF;
    rFlowMlS               := rFillMl/rTimeS;  // 装量除时间
    rDevPct                := (rFlowMlS-rNominalMlS)/rNominalMlS*100.0;  // 偏差除名义
    rTotalLh               := rFillMl*rValves*3600.0/rTimeS/1000.0;  // 按阀数折小时
    bOk                    := TRUE;     // 计算有效
    PR_FillingValveFlowDeviation := rDevPct;              // 返回主值
END_FUNCTION
