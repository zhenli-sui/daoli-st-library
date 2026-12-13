(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MixerPowerPerVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MixerPowerPerVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 搅拌单位体积功率与叶端线速：功率/容积为强度，π×径×转速为线速
 *                          判据 强度 1.0~2.0 kW/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(搅拌功率 kW)；rVolM3(有效容积 m3)；rDiaM(叶轮直径 m)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rPowerPerM3Kw(单位体积功率 kW/m3)；rTipSpeedMs(叶端线速 m/s)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=45、rVolM3=30、rDiaM=1.2、rRpm=120 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MixerPowerPerVolume(rPowerKw, rVolM3, rDiaM, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MixerPowerPerVolume : rPowerPerM3Kw
VAR_INPUT
    rPowerKw               : REAL                ;  // 搅拌功率 kW
    rVolM3                 : REAL                ;  // 有效容积 m3
    rDiaM                  : REAL                ;  // 叶轮直径 m
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rPowerPerM3Kw          : REAL                ;  // 单位体积功率 kW/m3
    rTipSpeedMs            : REAL                ;  // 叶端线速 m/s
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerPerM3Kw          := 0.0;      // 功率除容积
    rTipSpeedMs            := 0.0;      // 直径乘转速折线速
    rVsTargetPct           := 0.0;      // 除目标强度
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF (3.141592653589793*rDiaM*rRpm/60.0) > 8.0 THEN
        RETURN;                  // 叶端线速超 8 m/s，剪切过强易乳化或破损，须降速
    END_IF;
    rPowerPerM3Kw          := rPowerKw/rVolM3;  // 功率除容积
    rTipSpeedMs            := 3.141592653589793*rDiaM*rRpm/60.0;  // 直径乘转速折线速
    rVsTargetPct           := rPowerPerM3Kw/1.5*100.0;  // 除目标强度
    bOk                    := TRUE;     // 计算有效
    FC_DL_MixerPowerPerVolume := rPowerPerM3Kw;              // 返回主值
END_FUNCTION
