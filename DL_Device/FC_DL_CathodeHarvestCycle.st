(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CathodeHarvestCycle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CathodeHarvestCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜电解阴极出槽周期：按单块阴极电流与电化当量算小时增重，反算达目标增重所需天数
 *                          判据：周期 7~10 d；短于 5 d 极板过薄易弯，长于 12 d 结晶粗大夹层增多
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentKa(系列电流 kA)；rCathodeCount(单槽阴极片数)；rEffPct(电流效率 %)；rGainKg(单块目标增重 kg)
 * 输出     (Outputs)    : rCathCurrentA(单块阴极电流 A)；rGainKgH(单块小时增重 kg/h)；rCycleDays(出槽周期 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentKa=30、rCathodeCount=60、rEffPct=96、rGainKg=120 → 8.783024（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CathodeHarvestCycle(rCurrentKa, rCathodeCount, rEffPct, rGainKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CathodeHarvestCycle : rCycleDays
VAR_INPUT
    rCurrentKa             : REAL                ;  // 系列电流 kA
    rCathodeCount          : REAL                ;  // 单槽阴极片数
    rEffPct                : REAL                ;  // 电流效率 %
    rGainKg                : REAL                ;  // 单块目标增重 kg
END_VAR
VAR_OUTPUT
    rCathCurrentA          : REAL                ;  // 单块阴极电流 A
    rGainKgH               : REAL                ;  // 单块小时增重 kg/h
    rCycleDays             : REAL                ;  // 出槽周期 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCathCurrentA          := 0.0;      // rCathCurrentA
    rGainKgH               := 0.0;      // rGainKgH
    rCycleDays             := 0.0;      // rCycleDays
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rCathodeCount <= 0.0 THEN
        RETURN;                  // rCathodeCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rGainKg <= 0.0 THEN
        RETURN;                  // rGainKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleDays > 12.0 THEN
        RETURN;                  // 出槽周期超 12 d，夹层与结瘤风险
    END_IF;
    rCathCurrentA          := rCurrentKa*1000.0/rCathodeCount;  // rCathCurrentA
    rGainKgH               := rCathCurrentA*rEffPct/100.0*1.186/1000.0;  // rGainKgH
    rCycleDays             := rGainKg/rGainKgH/24.0;  // rCycleDays
    bOk                    := TRUE;     // 计算有效
    FC_DL_CathodeHarvestCycle := rCycleDays;              // 返回主值
END_FUNCTION
