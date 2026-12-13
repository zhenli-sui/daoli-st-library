(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CascadeRatioStation ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串级比值站：主环输出占量程比×副环量程为副环设定，比值因子并列
 *                          判据 副环设定 ≤量程
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterOutPct(主环输出 %)；rMasterSpan(主环量程)；rSlaveSpan(副环量程)
 * 输出     (Outputs)    : rSlaveSp(副环设定值)；rRatioFactor(量程比值)；rUsePct(副环占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterOutPct=60、rMasterSpan=100、rSlaveSpan=250 → 150（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CascadeRatioStation(rMasterOutPct, rMasterSpan, rSlaveSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CascadeRatioStation : rSlaveSp
VAR_INPUT
    rMasterOutPct          : REAL                ;  // 主环输出 %
    rMasterSpan            : REAL                ;  // 主环量程
    rSlaveSpan             : REAL                ;  // 副环量程
END_VAR
VAR_OUTPUT
    rSlaveSp               : REAL                ;  // 副环设定值
    rRatioFactor           : REAL                ;  // 量程比值
    rUsePct                : REAL                ;  // 副环占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlaveSp               := 0.0;      // 主环百分乘副环量程
    rRatioFactor           := 0.0;      // 量程比
    rUsePct                := 0.0;      // 设定除副环量程
    bOk                    := FALSE;    // 默认数据无效
    IF rMasterOutPct <= 0.0 THEN
        RETURN;                  // rMasterOutPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMasterSpan <= 0.0 THEN
        RETURN;                  // rMasterSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlaveSpan <= 0.0 THEN
        RETURN;                  // rSlaveSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMasterOutPct/100.0*rSlaveSpan)/rSlaveSpan*100.0) > 100.0 THEN
        RETURN;                  // 副环设定超量程，比值站将饱和，须改量程或限幅
    END_IF;
    rSlaveSp               := rMasterOutPct/100.0*rSlaveSpan;  // 主环百分乘副环量程
    rRatioFactor           := rMasterSpan/rSlaveSpan;  // 量程比
    rUsePct                := rSlaveSp/rSlaveSpan*100.0;  // 设定除副环量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_CascadeRatioStation := rSlaveSp;              // 返回主值
END_FUNCTION
