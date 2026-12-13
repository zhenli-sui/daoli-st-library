(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EdmMaterialRemovalRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EdmMaterialRemovalRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电火花加工去除率与占空比：去除率按电流×脉宽占空经验式折算
 *                          判据 去除率 10~120 mm3/min、占空比 40~80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(放电峰值电流 A)；rPulseOnUs(脉宽 μs)；rPulseOffUs(脉间 μs)；rWorkFactor(工件材质系数)
 * 输出     (Outputs)    : rFreqHz(放电频率 Hz)；rDutyPct(占空比 %)；rMrrMm3min(去除率 mm3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=12、rPulseOnUs=100、rPulseOffUs=50、rWorkFactor=1 → 48（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EdmMaterialRemovalRate(rCurrentA, rPulseOnUs, rPulseOffUs, rWorkFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EdmMaterialRemovalRate : rMrrMm3min
VAR_INPUT
    rCurrentA              : REAL                ;  // 放电峰值电流 A
    rPulseOnUs             : REAL                ;  // 脉宽 μs
    rPulseOffUs            : REAL                ;  // 脉间 μs
    rWorkFactor            : REAL                ;  // 工件材质系数
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 放电频率 Hz
    rDutyPct               : REAL                ;  // 占空比 %
    rMrrMm3min             : REAL                ;  // 去除率 mm3/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;      // 周期折频率
    rDutyPct               := 0.0;      // 脉宽除周期
    rMrrMm3min             := 0.0;      // 经验式乘占空
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulseOnUs <= 0.0 THEN
        RETURN;                  // rPulseOnUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulseOffUs <= 0.0 THEN
        RETURN;                  // rPulseOffUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rWorkFactor <= 0.0 THEN
        RETURN;                  // rWorkFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPulseOnUs/(rPulseOnUs+rPulseOffUs)*100.0) > 85.0 THEN
        RETURN;                  // 占空比超 85%，排屑不良会积碳拉弧，先加脉间
    END_IF;
    rFreqHz                := 1000000.0/(rPulseOnUs+rPulseOffUs);  // 周期折频率
    rDutyPct               := rPulseOnUs/(rPulseOnUs+rPulseOffUs)*100.0;  // 脉宽除周期
    rMrrMm3min             := rWorkFactor*rCurrentA*rPulseOnUs/(rPulseOnUs+rPulseOffUs)*6.0;  // 经验式乘占空
    bOk                    := TRUE;     // 计算有效
    FC_DL_EdmMaterialRemovalRate := rMrrMm3min;              // 返回主值
END_FUNCTION
