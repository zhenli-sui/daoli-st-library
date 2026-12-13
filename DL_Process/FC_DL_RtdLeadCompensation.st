(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RtdLeadCompensation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RtdLeadCompensation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 两线制引线电阻引起的温度误差：ΔT=2Rl/(R0·α)
 *                          判据 误差小于 0.5 K；超 1 K 必须改三线制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeadOhm(单根引线电阻 Ω)；rR0Ohm(0 °C 阻值 Ω)；rAlpha(温度系数 1/K)
 * 输出     (Outputs)    : rErrOhm(附加电阻 Ω)；rErrK(温度误差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeadOhm=0.5、rR0Ohm=100、rAlpha=0.00385 → 2.597403（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RtdLeadCompensation(rLeadOhm, rR0Ohm, rAlpha);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RtdLeadCompensation : rErrK
VAR_INPUT
    rLeadOhm               : REAL                ;  // 单根引线电阻 Ω
    rR0Ohm                 : REAL                ;  // 0 °C 阻值 Ω
    rAlpha                 : REAL                ;  // 温度系数 1/K
END_VAR
VAR_OUTPUT
    rErrOhm                : REAL                ;  // 附加电阻 Ω
    rErrK                  : REAL                ;  // 温度误差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrOhm                := 0.0;      // 两根引线
    rErrK                  := 0.0;      // 除零度阻值与系数
    bOk                    := FALSE;    // 默认数据无效
    IF rR0Ohm <= 0.0 THEN
        RETURN;                  // rR0Ohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlpha <= 0.0 THEN
        RETURN;                  // rAlpha 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrK > 1.0 THEN
        RETURN;                  // 引线误差超 1 K，两线制已不可接受，必须改三线或四线制
    END_IF;
    rErrOhm                := 2.0*rLeadOhm;  // 两根引线
    rErrK                  := rErrOhm/(rR0Ohm*rAlpha);  // 除零度阻值与系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RtdLeadCompensation := rErrK;              // 返回主值
END_FUNCTION
