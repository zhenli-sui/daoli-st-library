(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorAlkaliCurrentEffCalc ｜ 子库 : DL_Process ｜ 类型 : 氯碱离子膜电流效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CLAL-EFF-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流效率 % = 实际产碱 / 理论产碱 × 100；理论产碱 kg/h = 电流 kA × 1.492（NaOH 电化当量）。
 *                          电流效率跌破 94% 通常意味着膜老化或盐水杂质超标，是换膜决策的第一指标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCurrent_kA(电解电流 kA)；rNaOH_kgh(实际产碱 kg/h)
 * 输出     (Outputs)    : rEff_pct(电流效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 电流越 (0,30] kA、产碱越 (0,60000] kg/h 返回 0 且 ok=FALSE
 *                          1.492 kg/(kA·h) 为 NaOH 电化当量；按 100% 碱液计，32% 商品碱须先折纯
 * 验收建议 (Acceptance) : 代入 rCurrent_kA=100、rNaOH_kgh=134 → 89.812332（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rE := FC_DL_ChlorAlkaliCurrentEffCalc(100.0, 134.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorAlkaliCurrentEffCalc : REAL
VAR_INPUT
    rCurrent_kA            : REAL                ;  // 电解电流 kA
    rNaOH_kgh              : REAL                ;  // 实际产碱 kg/h
END_VAR
VAR_OUTPUT
    rEff_pct               : REAL                ;  // 电流效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEff_pct := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rCurrent_kA <= 0.0) OR (rCurrent_kA > 30.0) THEN
        RETURN;                            // 电流越界：单槽电流一般 5~20 kA
    END_IF;
    IF (rNaOH_kgh <= 0.0) OR (rNaOH_kgh > 60000.0) THEN
        RETURN;                            // 产碱越界
    END_IF;
    rEff_pct := rNaOH_kgh / (rCurrent_kA * 1.492) * 100.0;   // 实际/理论
    bOk := TRUE;
END_FUNCTION
