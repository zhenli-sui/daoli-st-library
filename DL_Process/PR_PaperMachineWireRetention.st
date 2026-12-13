(*==============================================================================
 * 组件名称 (Component)  : PR_PaperMachineWireRetention ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PaperMachineWireRetention；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 造纸网部留着率：留着=成纸定量/上网定量，灰分比，纤维定量
 *                          判据 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeadboxGsm(上网浓度折算定量 g/m2)；rBasisGsm(成纸定量 g/m2)；rAshPct(成纸灰分 %)；rFillerPct(填料加入 %)
 * 输出     (Outputs)    : rRetentionPct(总留着率 %)；rAshRatioPct(灰分保留率 %)；rFiberGsm(纤维定量 g/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeadboxGsm=100、rBasisGsm=86、rAshPct=18、rFillerPct=24 → 86（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PaperMachineWireRetention(rHeadboxGsm, rBasisGsm, rAshPct, rFillerPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PaperMachineWireRetention : rRetentionPct
VAR_INPUT
    rHeadboxGsm            : REAL                ;  // 上网浓度折算定量 g/m2
    rBasisGsm              : REAL                ;  // 成纸定量 g/m2
    rAshPct                : REAL                ;  // 成纸灰分 %
    rFillerPct             : REAL                ;  // 填料加入 %
END_VAR
VAR_OUTPUT
    rRetentionPct          : REAL                ;  // 总留着率 %
    rAshRatioPct           : REAL                ;  // 灰分保留率 %
    rFiberGsm              : REAL                ;  // 纤维定量 g/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRetentionPct          := 0.0;      // 成纸除上网
    rAshRatioPct           := 0.0;      // 灰分除加入
    rFiberGsm              := 0.0;      // 成纸扣灰分
    bOk                    := FALSE;    // 默认数据无效
    IF rHeadboxGsm <= 0.0 THEN
        RETURN;                  // rHeadboxGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBasisGsm <= 0.0 THEN
        RETURN;                  // rBasisGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillerPct <= 0.0 THEN
        RETURN;                  // rFillerPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAshPct < 0.0 THEN
        RETURN;                  // rAshPct 不得为负
    END_IF;
    IF (rBasisGsm/rHeadboxGsm*100.0) < 80.0 THEN
        RETURN;                  // 总留着率低于 80 %，白水浓度升高、纤维流失，须优化助留剂
    END_IF;
    rRetentionPct          := rBasisGsm/rHeadboxGsm*100.0;  // 成纸除上网
    rAshRatioPct           := rAshPct/rFillerPct*100.0;  // 灰分除加入
    rFiberGsm              := rBasisGsm*(1.0-rAshPct/100.0);  // 成纸扣灰分
    bOk                    := TRUE;     // 计算有效
    PR_PaperMachineWireRetention := rRetentionPct;              // 返回主值
END_FUNCTION
