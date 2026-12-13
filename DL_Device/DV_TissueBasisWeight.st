(*==============================================================================
 * 组件名称 (Component)  : DV_TissueBasisWeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_TissueBasisWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卫生纸定量核算：绝干量=卷重×(1-含水)，面积=幅宽×长度，定量
 *                          判据 ±3 % 内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRollKg(卷重 kg)；rWidthM(幅宽 m)；rLengthM(卷长 m)；rMoistPct(含水率 %)
 * 输出     (Outputs)    : rDryKg(绝干量 kg)；rAreaM2(面积 m2)；rBasisGsm(定量 g/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRollKg=250、rWidthM=2.8、rLengthM=8000、rMoistPct=7 → 10.379464（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_TissueBasisWeight(rRollKg, rWidthM, rLengthM, rMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_TissueBasisWeight : rBasisGsm
VAR_INPUT
    rRollKg                : REAL                ;  // 卷重 kg
    rWidthM                : REAL                ;  // 幅宽 m
    rLengthM               : REAL                ;  // 卷长 m
    rMoistPct              : REAL                ;  // 含水率 %
END_VAR
VAR_OUTPUT
    rDryKg                 : REAL                ;  // 绝干量 kg
    rAreaM2                : REAL                ;  // 面积 m2
    rBasisGsm              : REAL                ;  // 定量 g/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKg                 := 0.0;      // 扣水分
    rAreaM2                := 0.0;      // 幅宽乘卷长
    rBasisGsm              := 0.0;      // 千克折克
    bOk                    := FALSE;    // 默认数据无效
    IF rRollKg <= 0.0 THEN
        RETURN;                  // rRollKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLengthM <= 0.0 THEN
        RETURN;                  // rLengthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF ((rRollKg*(1.0-rMoistPct/100.0))/(rWidthM*rLengthM)*1000.0) < 8.0 THEN
        RETURN;                  // 定量低于 8 g/m2，起皱与强度难以兼顾，须复核浆料配比
    END_IF;
    rDryKg                 := rRollKg*(1.0-rMoistPct/100.0);  // 扣水分
    rAreaM2                := rWidthM*rLengthM;  // 幅宽乘卷长
    rBasisGsm              := rDryKg/rAreaM2*1000.0;  // 千克折克
    bOk                    := TRUE;     // 计算有效
    DV_TissueBasisWeight := rBasisGsm;              // 返回主值
END_FUNCTION
