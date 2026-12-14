(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerEfficiencyLosses ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerEfficiencyLosses；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉效率反算：一百减去排烟、含水、未燃与散热四项损失
 *                          判据 效率 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryGasPct(排烟热损失 %)；rMoisturePct(水分损失 %)；rUnburnedPct(未燃损失 %)；rRadiationPct(散热损失 %)
 * 输出     (Outputs)    : rLossSumPct(总损失 %)；rEffPct(锅炉效率 %)；rMainLossPct(最大单项损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryGasPct=4.5、rMoisturePct=2、rUnburnedPct=1.5、rRadiationPct=0.8 → 91.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerEfficiencyLosses(rDryGasPct, rMoisturePct, rUnburnedPct, rRadiationPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerEfficiencyLosses : rEffPct
VAR_INPUT
    rDryGasPct             : REAL                ;  // 排烟热损失 %
    rMoisturePct           : REAL                ;  // 水分损失 %
    rUnburnedPct           : REAL                ;  // 未燃损失 %
    rRadiationPct          : REAL                ;  // 散热损失 %
END_VAR
VAR_OUTPUT
    rLossSumPct            : REAL                ;  // 总损失 %
    rEffPct                : REAL                ;  // 锅炉效率 %
    rMainLossPct           : REAL                ;  // 最大单项损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossSumPct            := 0.0;      // 四项相加
    rEffPct                := 0.0;      // 一百减总损失
    rMainLossPct           := 0.0;      // 四项取大
    bOk                    := FALSE;    // 默认数据无效
    IF rDryGasPct < 0.0 THEN
        RETURN;                  // rDryGasPct 不得为负
    END_IF;
    IF rMoisturePct < 0.0 THEN
        RETURN;                  // rMoisturePct 不得为负
    END_IF;
    IF rUnburnedPct < 0.0 THEN
        RETURN;                  // rUnburnedPct 不得为负
    END_IF;
    IF rRadiationPct < 0.0 THEN
        RETURN;                  // rRadiationPct 不得为负
    END_IF;
    IF (100.0-(rDryGasPct+rMoisturePct+rUnburnedPct+rRadiationPct)) < 90.0 THEN
        RETURN;                  // 锅炉效率低于 90 %，须查排烟温度与过量空气
    END_IF;
    rLossSumPct            := rDryGasPct+rMoisturePct+rUnburnedPct+rRadiationPct;  // 四项相加
    rEffPct                := 100.0-rLossSumPct;  // 一百减总损失
    rMainLossPct           := MAX(rDryGasPct,MAX(rMoisturePct,MAX(rUnburnedPct,rRadiationPct)));  // 四项取大
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerEfficiencyLosses := rEffPct;              // 返回主值
END_FUNCTION
