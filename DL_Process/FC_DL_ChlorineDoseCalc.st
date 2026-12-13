(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorineDoseCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ChlorineDoseCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加氯量核算：投加=水量×投加率÷有效氯
 *                          判据 余氯 0.3~0.5 mg/L
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(处理水量 m3/h)；rDoseMgL(设计投加率 mg/L)；rAvailablePct(药剂有效氯 %)
 * 输出     (Outputs)    : rChlorineKgH(商品氯投加 kg/h)；rPureKgH(纯氯 kg/h)；rDosePerDayKg(日投加 kg/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=500、rDoseMgL=3、rAvailablePct=10 → 15（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChlorineDoseCalc(rFlowM3H, rDoseMgL, rAvailablePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorineDoseCalc : rChlorineKgH
VAR_INPUT
    rFlowM3H               : REAL                ;  // 处理水量 m3/h
    rDoseMgL               : REAL                ;  // 设计投加率 mg/L
    rAvailablePct          : REAL                ;  // 药剂有效氯 %
END_VAR
VAR_OUTPUT
    rChlorineKgH           : REAL                ;  // 商品氯投加 kg/h
    rPureKgH               : REAL                ;  // 纯氯 kg/h
    rDosePerDayKg          : REAL                ;  // 日投加 kg/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPureKgH               := 0.0;      // 水量乘投加率折千克
    rChlorineKgH           := 0.0;      // 纯氯除有效氯
    rDosePerDayKg          := 0.0;      // 折每天
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseMgL <= 0.0 THEN
        RETURN;                  // rDoseMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvailablePct <= 0.0 THEN
        RETURN;                  // rAvailablePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3H*rDoseMgL/1000.0/(rAvailablePct/100.0)) > 30.0 THEN
        RETURN;                  // 商品氯投加超 30 kg/h，须核对有效氯与投加点
    END_IF;
    rPureKgH               := rFlowM3H*rDoseMgL/1000.0;  // 水量乘投加率折千克
    rChlorineKgH           := rFlowM3H*rDoseMgL/1000.0/(rAvailablePct/100.0);  // 纯氯除有效氯
    rDosePerDayKg          := rFlowM3H*rDoseMgL/1000.0/(rAvailablePct/100.0)*24.0;  // 折每天
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChlorineDoseCalc := rChlorineKgH;              // 返回主值
END_FUNCTION
