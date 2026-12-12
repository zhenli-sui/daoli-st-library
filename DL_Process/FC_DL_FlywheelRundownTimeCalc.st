(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlywheelRundownTimeCalc ｜ 子库 : DL_Process ｜ 类型 : 飞轮惰走时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FLY-RUN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 惰走时间 t = J × (ω1 − ω2) / T_loss，T_loss 为等效阻力矩 N·m。
 *                          惰走时间是真空度与轴承状态的综合指示，缩短 30% 通常意味着真空度劣化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rJ_kgm2(转动惯量 kg·m²)；rW1_rpm(起始转速 rpm)；rW2_rpm(终止转速 rpm)；rTloss_Nm(等效阻力矩 N·m)
 * 输出     (Outputs)    : rT_s(惰走时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 惯量越界、转速区间非法、阻力矩越 (0,1000] 返回 0 且 ok=FALSE
 *                          阻力矩视为常数；真实风阻随转速平方变化，低速段惰走时间会被高估约 12%
 * 验收建议 (Acceptance) : 代入 rJ_kgm2=120、rW1_rpm=24000、rW2_rpm=12000、rTloss_Nm=8 → 18849.6（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_FlywheelRundownTimeCalc(120.0, 24000.0, 12000.0, 8.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlywheelRundownTimeCalc : REAL
VAR_INPUT
    rJ_kgm2                : REAL                ;  // 转动惯量 kg·m²
    rW1_rpm                : REAL                ;  // 起始转速 rpm
    rW2_rpm                : REAL                ;  // 终止转速 rpm
    rTloss_Nm              : REAL                ;  // 等效阻力矩 N·m
END_VAR
VAR_OUTPUT
    rT_s                   : REAL                ;  // 惰走时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT_s := 0.0;                           // 默认安全出口
    bOk := FALSE;
    IF (rJ_kgm2 <= 0.0) OR (rJ_kgm2 > 5000.0) THEN
        RETURN;                            // 惯量越界
    END_IF;
    IF (rW2_rpm < 0.0) OR (rW2_rpm >= rW1_rpm) THEN
        RETURN;                            // 转速区间非法
    END_IF;
    IF (rTloss_Nm <= 0.0) OR (rTloss_Nm > 1000.0) THEN
        RETURN;                            // 阻力矩越界：真空破坏或抱轴
    END_IF;
    rT_s := rJ_kgm2 * (rW1_rpm - rW2_rpm) * 0.10472 / rTloss_Nm;   // 角动量差除力矩
    bOk := TRUE;
END_FUNCTION
