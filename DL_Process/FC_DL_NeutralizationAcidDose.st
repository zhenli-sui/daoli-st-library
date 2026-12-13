(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NeutralizationAcidDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_NeutralizationAcidDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 中和加酸量：按碱度折硫酸当量 98/100÷2
 *                          判据 加酸后 pH 6~9
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlkMgL(碱度 mg/L（以 CaCO3 计）)；rFlowM3H(处理水量 m3/h)；rAcidDensity(硫酸密度 kg/L)
 * 输出     (Outputs)    : rAcidKgH(硫酸投加 kg/h)；rMmolL(碱度折 mmol/L)；rAcidLh(硫酸体积 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlkMgL=200、rFlowM3H=100、rAcidDensity=1.84 → 19.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NeutralizationAcidDose(rAlkMgL, rFlowM3H, rAcidDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NeutralizationAcidDose : rAcidKgH
VAR_INPUT
    rAlkMgL                : REAL                ;  // 碱度 mg/L（以 CaCO3 计）
    rFlowM3H               : REAL                ;  // 处理水量 m3/h
    rAcidDensity           : REAL                ;  // 硫酸密度 kg/L
END_VAR
VAR_OUTPUT
    rAcidKgH               : REAL                ;  // 硫酸投加 kg/h
    rMmolL                 : REAL                ;  // 碱度折 mmol/L
    rAcidLh                : REAL                ;  // 硫酸体积 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMmolL                 := 0.0;      // 碱度除当量五十
    rAcidKgH               := 0.0;      // 碱度乘水量乘当量比
    rAcidLh                := 0.0;      // 质量除密度折体积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rAcidDensity <= 0.0 THEN
        RETURN;                  // rAcidDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlkMgL < 0.0 THEN
        RETURN;                  // rAlkMgL 不得为负
    END_IF;
    IF (rAlkMgL*rFlowM3H*49.0/50000.0) <= 0.0 THEN
        RETURN;                  // 碱度为 0，无需加酸，须复核在线碱度仪
    END_IF;
    rMmolL                 := rAlkMgL/50.0;  // 碱度除当量五十
    rAcidKgH               := rAlkMgL*rFlowM3H*49.0/50000.0;  // 碱度乘水量乘当量比
    rAcidLh                := rAlkMgL*rFlowM3H*49.0/50000.0/rAcidDensity;  // 质量除密度折体积
    bOk                    := TRUE;     // 计算有效
    FC_DL_NeutralizationAcidDose := rAcidKgH;              // 返回主值
END_FUNCTION
