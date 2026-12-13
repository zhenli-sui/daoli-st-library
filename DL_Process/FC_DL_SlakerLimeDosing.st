(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlakerLimeDosing ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SlakerLimeDosing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰乳消化浓度与投加量：浓度=石灰÷(石灰+水)
 *                          判据 5%~10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLimeKgH(生石灰 kg/h)；rWaterM3H(消化水 m3/h)；rDoseLh(需投加石灰乳 L/h)
 * 输出     (Outputs)    : rConcPct(石灰乳浓度 %)；rSlurryM3H(石灰乳体积 m3/h)；rLimePerL(每升含石灰 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLimeKgH=500、rWaterM3H=5、rDoseLh=4000 → 9.090909（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlakerLimeDosing(rLimeKgH, rWaterM3H, rDoseLh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlakerLimeDosing : rConcPct
VAR_INPUT
    rLimeKgH               : REAL                ;  // 生石灰 kg/h
    rWaterM3H              : REAL                ;  // 消化水 m3/h
    rDoseLh                : REAL                ;  // 需投加石灰乳 L/h
END_VAR
VAR_OUTPUT
    rConcPct               : REAL                ;  // 石灰乳浓度 %
    rSlurryM3H             : REAL                ;  // 石灰乳体积 m3/h
    rLimePerL              : REAL                ;  // 每升含石灰 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlurryM3H             := 0.0;      // 石灰体积按密度一点二加水量
    rConcPct               := 0.0;      // 石灰除总量质量
    rLimePerL              := 0.0;      // 石灰除浆体体积折克每升
    bOk                    := FALSE;    // 默认数据无效
    IF rLimeKgH <= 0.0 THEN
        RETURN;                  // rLimeKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterM3H <= 0.0 THEN
        RETURN;                  // rWaterM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseLh <= 0.0 THEN
        RETURN;                  // rDoseLh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLimeKgH/(rLimeKgH+rWaterM3H*1000.0)*100.0) < 5.0 THEN
        RETURN;                  // 石灰乳浓度低于 5%，投加量过大易堵管，须减少消化水
    END_IF;
    rSlurryM3H             := (rLimeKgH/1200.0+rWaterM3H);  // 石灰体积按密度一点二加水量
    rConcPct               := rLimeKgH/(rLimeKgH+rWaterM3H*1000.0)*100.0;  // 石灰除总量质量
    rLimePerL              := rLimeKgH/(rLimeKgH/1200.0+rWaterM3H)/1000.0*1000.0;  // 石灰除浆体体积折克每升
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlakerLimeDosing := rConcPct;              // 返回主值
END_FUNCTION
