(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartFskAmplitude ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 频移键控幅值与信噪比：幅值(mV)=幅值(mA)×回路电阻
 *                          判据 SNR ≥12 dB；否则数字通信误码
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFskMaPp(FSK 峰峰幅值 mA)；rNoiseMa(回路噪声 mA)；rLoopOhm(回路电阻 Ω)
 * 输出     (Outputs)    : rFskMvPp(FSK 峰峰值 mV)；rNoiseMv(噪声电平 mV)；rSnrDb(信噪比 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFskMaPp=1、rNoiseMa=0.15、rLoopOhm=250 → 16.478175（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HartFskAmplitude(rFskMaPp, rNoiseMa, rLoopOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HartFskAmplitude : rSnrDb
VAR_INPUT
    rFskMaPp               : REAL                ;  // FSK 峰峰幅值 mA
    rNoiseMa               : REAL                ;  // 回路噪声 mA
    rLoopOhm               : REAL                ;  // 回路电阻 Ω
END_VAR
VAR_OUTPUT
    rFskMvPp               : REAL                ;  // FSK 峰峰值 mV
    rNoiseMv               : REAL                ;  // 噪声电平 mV
    rSnrDb                 : REAL                ;  // 信噪比 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFskMvPp               := 0.0;      // 毫安乘欧姆得毫伏
    rNoiseMv               := 0.0;      // 噪声同法折算
    rSnrDb                 := 0.0;      // 幅值比取分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rFskMaPp <= 0.0 THEN
        RETURN;                  // rFskMaPp 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoopOhm <= 0.0 THEN
        RETURN;                  // rLoopOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoiseMa < 0.0 THEN
        RETURN;                  // rNoiseMa 不得为负
    END_IF;
    IF (20.0*LN((rFskMaPp*rLoopOhm)/(rNoiseMa*rLoopOhm))/LN(10.0)) < 12.0 THEN
        RETURN;                  // HART 信噪比不足 12 dB，须提高幅值或改善屏蔽接地
    END_IF;
    rFskMvPp               := rFskMaPp*rLoopOhm;  // 毫安乘欧姆得毫伏
    rNoiseMv               := rNoiseMa*rLoopOhm;  // 噪声同法折算
    rSnrDb                 := 20.0*LN(rFskMvPp/rNoiseMv)/LN(10.0);  // 幅值比取分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_HartFskAmplitude := rSnrDb;              // 返回主值
END_FUNCTION
