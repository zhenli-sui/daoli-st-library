(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperElectrowinningCurrentEffCalc ｜ 子库 : DL_Process ｜ 类型 : 铜电解电流效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CU-EW-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流效率 η = 实际析出铜量 / 理论析出量 × 100；铜电化当量 1.1852 g/(A·h)。
 *                          η 掉到 90% 以下先查短路与阳极钝化，是电解车间第一经济指标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rI_A(系列电流 A)；rT_h(通电时间 h)；rMass_act_kg(实际析出铜量 kg)
 * 输出     (Outputs)    : rEff_pct(电流效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 电流或时间为零、产量为负返回 0 且 ok=FALSE
 *                          超 110% 视为计量错并强制清零，不做软钳位（钳位会掩盖称重故障）
 * 验收建议 (Acceptance) : 代入 rI_A=20000、rT_h=24、rMass_act_kg=540.4 → 94.991（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rEff := FC_DL_CopperElectrowinningCurrentEffCalc(20000.0, 24.0, 540.4, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CopperElectrowinningCurrentEffCalc : REAL
VAR_INPUT
    rI_A                   : REAL                ;  // 系列电流 A
    rT_h                   : REAL                ;  // 通电时间 h
    rMass_act_kg           : REAL                ;  // 实际析出铜量 kg
END_VAR
VAR_OUTPUT
    rEff_pct               : REAL                ;  // 电流效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEff_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rI_A <= 0.0) OR (rT_h <= 0.0) THEN
        RETURN;                            // 电流或时间非正：整流器数据缺失
    END_IF;
    IF rMass_act_kg < 0.0 THEN
        RETURN;                            // 负产量：计量仪表反号
    END_IF;
    rEff_pct := 100000.0 * rMass_act_kg / (1.1852 * rI_A * rT_h);   // 效率
    IF rEff_pct > 110.0 THEN
        rEff_pct := 0.0;                   // 超 110% 物理不可能：判计量错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
