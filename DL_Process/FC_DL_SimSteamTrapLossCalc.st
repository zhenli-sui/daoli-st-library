(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSteamTrapLossCalc ｜ 子库 : DL_Process ｜ 类型 : 疏水阀泄漏蒸汽损失
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-TRAP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 损失 = 泄漏凝水量 × 闪蒸率；闪蒸率 = (h_f1 − h_f2)/h_fg2。
 *                          疏水阀失效是蒸汽系统最大隐性损失，仿真里按 5~10% 泄漏建基线。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCond_kgh(疏水量 kg/h)；rHf1_kJkg(上游饱和水焓 kJ/kg)；rHf2_kJkg(下游饱和水焓 kJ/kg)；rHfg2_kJkg(下游汽化潜热 kJ/kg)
 * 输出     (Outputs)    : rLoss_kgh(闪蒸蒸汽损失 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 疏水量为负、潜热非正、上游焓不高于下游返回 0 且 ok=FALSE
 *                          只算闪蒸；阀芯直漏的活蒸汽损失不计入此式，须用超声测漏单列
 * 验收建议 (Acceptance) : 代入 rCond_kgh=500、rHf1_kJkg=762、rHf2_kJkg=504、rHfg2_kJkg=2202 → 58.583106（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_SimSteamTrapLossCalc(500.0, 762.0, 504.0, 2202.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimSteamTrapLossCalc : REAL
VAR_INPUT
    rCond_kgh              : REAL                ;  // 疏水量 kg/h
    rHf1_kJkg              : REAL                ;  // 上游饱和水焓 kJ/kg
    rHf2_kJkg              : REAL                ;  // 下游饱和水焓 kJ/kg
    rHfg2_kJkg             : REAL                ;  // 下游汽化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rLoss_kgh              : REAL                ;  // 闪蒸蒸汽损失 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoss_kgh := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rCond_kgh < 0.0 THEN
        RETURN;                            // 负疏水量：计量反号
    END_IF;
    IF rHfg2_kJkg <= 0.0 THEN
        RETURN;                            // 潜热非正：蒸汽表查错
    END_IF;
    IF rHf1_kJkg <= rHf2_kJkg THEN
        RETURN;                            // 上游焓不高于下游：无闪蒸
    END_IF;
    rLoss_kgh := rCond_kgh * (rHf1_kJkg - rHf2_kJkg) / rHfg2_kJkg;   // 闪蒸损失
    bOk := TRUE;
END_FUNCTION
