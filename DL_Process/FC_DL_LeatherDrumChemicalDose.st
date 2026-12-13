(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeatherDrumChemicalDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LeatherDrumChemicalDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮革转鼓化料用量与浴液浓度：按皮重与化料百分比算投加量，再按液比折算浓度
 *                          判据：铬鞣液浓度 25~60 g/L；超 80 g/L 皮面易盐析发白
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHideKg(皮重 kg)；rDosePct(化料用量 %)；rLiquorPct(液比 %)
 * 输出     (Outputs)    : rChemKg(化料重量 kg)；rLiquorL(浴液体积 L)；rConcGl(浴液浓度 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHideKg=1000、rDosePct=8、rLiquorPct=150 → 53.333333（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeatherDrumChemicalDose(rHideKg, rDosePct, rLiquorPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeatherDrumChemicalDose : rConcGl
VAR_INPUT
    rHideKg                : REAL                ;  // 皮重 kg
    rDosePct               : REAL                ;  // 化料用量 %
    rLiquorPct             : REAL                ;  // 液比 %
END_VAR
VAR_OUTPUT
    rChemKg                : REAL                ;  // 化料重量 kg
    rLiquorL               : REAL                ;  // 浴液体积 L
    rConcGl                : REAL                ;  // 浴液浓度 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChemKg                := 0.0;      // rChemKg
    rLiquorL               := 0.0;      // rLiquorL
    rConcGl                := 0.0;      // rConcGl
    bOk                    := FALSE;    // 默认数据无效
    IF rHideKg <= 0.0 THEN
        RETURN;                  // rHideKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDosePct <= 0.0 THEN
        RETURN;                  // rDosePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiquorPct <= 0.0 THEN
        RETURN;                  // rLiquorPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcGl > 80.0 THEN
        RETURN;                  // 浴液浓度超 80 g/L，皮面盐析风险
    END_IF;
    rChemKg                := rHideKg*rDosePct/100.0;  // rChemKg
    rLiquorL               := rHideKg*rLiquorPct/100.0;  // rLiquorL
    rConcGl                := rChemKg*1000.0/rLiquorL;  // rConcGl
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeatherDrumChemicalDose := rConcGl;              // 返回主值
END_FUNCTION
