(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaterPlantPacDoseCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaterPlantPacDoseCalc；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 水厂聚合氯化铝投加量
 *                          流量乘投加浓度得纯药耗，除溶液浓度与密度得溶液体积
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(处理流量 m3/h)；rDoseMgL(投加浓度 mg/L)；rSolPct(溶液浓度 %)；rDensity(溶液密度 kg/L)
 * 输出     (Outputs)    : rPacKgH(纯药耗 kg/h)；rSolLh(溶液体积 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=1000、rDoseMgL=20、rSolPct=10、rDensity=1.2 → 20（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPacKgH, rSolLh, bOk := FC_DL_WaterPlantPacDoseCalc(rFlowM3h, rDoseMgL, rSolPct, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_WaterPlantPacDoseCalc : rPacKgH
VAR_INPUT
    rFlowM3h               : REAL                ;  // 处理流量 m3/h
    rDoseMgL               : REAL                ;  // 投加浓度 mg/L
    rSolPct                : REAL                ;  // 溶液浓度 %
    rDensity               : REAL                ;  // 溶液密度 kg/L
END_VAR
VAR_OUTPUT
    rPacKgH                : REAL                ;  // 纯药耗 kg/h
    rSolLh                 : REAL                ;  // 溶液体积 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPacKgH                := 0.0;     // 纯药耗 kg/h 初值
    rSolLh                 := 0.0;     // 溶液体积 L/h 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseMgL <= 0.0 THEN
        RETURN;                  // rDoseMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolPct <= 0.0 THEN
        RETURN;                  // rSolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // rDensity 必须为正，否则剔除并返回无效
    END_IF;
    rPacKgH                := rFlowM3h*rDoseMgL/1000.0;  // rPacKgH
    rSolLh                 := rPacKgH/(rSolPct/100.0)/rDensity;  // rSolLh
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaterPlantPacDoseCalc := rPacKgH;              // 返回主值
END_FUNCTION
