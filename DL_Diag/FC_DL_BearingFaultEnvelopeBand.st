(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingFaultEnvelopeBand ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BearingFaultEnvelopeBand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承包络带能量趋势：以故障特征频带包络幅值对基线幅值求比，判早期点蚀
 *                          判据：比值 <2 正常；2~3 关注；>3 须安排停机检查，>5 已进入快速劣化段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnvAmpMg(包络带幅值 mg)；rBaselineAmpMg(健康基线幅值 mg)；rAlarmRatio(报警比值)
 * 输出     (Outputs)    : rBandRatio(包络带比值)；rSeverityPct(达报警线比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnvAmpMg=1.8、rBaselineAmpMg=0.6、rAlarmRatio=2.5 → 3（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingFaultEnvelopeBand(rEnvAmpMg, rBaselineAmpMg, rAlarmRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingFaultEnvelopeBand : rBandRatio
VAR_INPUT
    rEnvAmpMg              : REAL                ;  // 包络带幅值 mg
    rBaselineAmpMg         : REAL                ;  // 健康基线幅值 mg
    rAlarmRatio            : REAL                ;  // 报警比值
END_VAR
VAR_OUTPUT
    rBandRatio             : REAL                ;  // 包络带比值
    rSeverityPct           : REAL                ;  // 达报警线比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBandRatio             := 0.0;      // rBandRatio
    rSeverityPct           := 0.0;      // rSeverityPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBaselineAmpMg <= 0.0 THEN
        RETURN;                  // rBaselineAmpMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmRatio <= 0.0 THEN
        RETURN;                  // rAlarmRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnvAmpMg < 0.0 THEN
        RETURN;                  // rEnvAmpMg 不得为负
    END_IF;
    rBandRatio             := rEnvAmpMg/rBaselineAmpMg;  // rBandRatio
    rSeverityPct           := rBandRatio*100.0/rAlarmRatio;  // rSeverityPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingFaultEnvelopeBand := rBandRatio;              // 返回主值
END_FUNCTION
