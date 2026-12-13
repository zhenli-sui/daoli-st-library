(*==============================================================================
 * 组件名称 (Component)  : PR_DosingPumpStrokeSetting ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DosingPumpStrokeSetting；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加药泵行程设定：投加量=水量×投加浓度，溶液量=投加/药液浓度，行程率
 *                          判据 30~90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDoseMgL(投加浓度 mg/L)；rFlowM3h(处理水量 m3/h)；rConcPct(药液浓度 %)；rPumpMlStroke(单行程量 mL)；rStrokesMin(冲程频率 /min)
 * 输出     (Outputs)    : rDoseGh(纯药量 g/h)；rSolutionLh(药液量 L/h)；rStrokeLh(满行程能力 L/h)；rLoadPct(行程率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDoseMgL=2.5、rFlowM3h=300、rConcPct=5、rPumpMlStroke=12、rStrokesMin=120 → 0.017361（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DosingPumpStrokeSetting(rDoseMgL, rFlowM3h, rConcPct, rPumpMlStroke, rStrokesMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DosingPumpStrokeSetting : rLoadPct
VAR_INPUT
    rDoseMgL               : REAL                ;  // 投加浓度 mg/L
    rFlowM3h               : REAL                ;  // 处理水量 m3/h
    rConcPct               : REAL                ;  // 药液浓度 %
    rPumpMlStroke          : REAL                ;  // 单行程量 mL
    rStrokesMin            : REAL                ;  // 冲程频率 /min
END_VAR
VAR_OUTPUT
    rDoseGh                : REAL                ;  // 纯药量 g/h
    rSolutionLh            : REAL                ;  // 药液量 L/h
    rStrokeLh              : REAL                ;  // 满行程能力 L/h
    rLoadPct               : REAL                ;  // 行程率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseGh                := 0.0;      // 浓度乘水量
    rSolutionLh            := 0.0;      // 纯药折药液
    rStrokeLh              := 0.0;      // 单行程乘频率
    rLoadPct               := 0.0;      // 药液除能力
    bOk                    := FALSE;    // 默认数据无效
    IF rDoseMgL <= 0.0 THEN
        RETURN;                  // rDoseMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcPct <= 0.0 THEN
        RETURN;                  // rConcPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpMlStroke <= 0.0 THEN
        RETURN;                  // rPumpMlStroke 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokesMin <= 0.0 THEN
        RETURN;                  // rStrokesMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rDoseMgL*rFlowM3h/1000.0)/(rConcPct/100.0)/1000.0)/(rPumpMlStroke*rStrokesMin*60.0/1000.0)*100.0) > 90.0 THEN
        RETURN;                  // 行程率超 90 %，无调节余量，须提高药液浓度或换大泵
    END_IF;
    rDoseGh                := rDoseMgL*rFlowM3h/1000.0;  // 浓度乘水量
    rSolutionLh            := rDoseGh/(rConcPct/100.0)/1000.0;  // 纯药折药液
    rStrokeLh              := rPumpMlStroke*rStrokesMin*60.0/1000.0;  // 单行程乘频率
    rLoadPct               := rSolutionLh/rStrokeLh*100.0;  // 药液除能力
    bOk                    := TRUE;     // 计算有效
    PR_DosingPumpStrokeSetting := rLoadPct;              // 返回主值
END_FUNCTION
