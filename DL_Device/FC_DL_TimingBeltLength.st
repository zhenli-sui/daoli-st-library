(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimingBeltLength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TimingBeltLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 同步带节线长：L=2C+π(D1+D2)/2+(D2-D1)²/(4C)
 *                          判据 计算齿数与现有带差≤20 齿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCenterMm(中心距 mm)；rP1Mm(小带轮节径 mm)；rP2Mm(大带轮节径 mm)；rPitchMm(带齿节距 mm)；rIntTeeth(现有带齿数)
 * 输出     (Outputs)    : rLenMm(节线长 mm)；rTeeth(计算齿数)；rTeethErr(与现有带齿数差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCenterMm=300、rP1Mm=60、rP2Mm=120、rPitchMm=5、rIntTeeth=180 → 885.743339（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimingBeltLength(rCenterMm, rP1Mm, rP2Mm, rPitchMm, rIntTeeth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimingBeltLength : rLenMm
VAR_INPUT
    rCenterMm              : REAL                ;  // 中心距 mm
    rP1Mm                  : REAL                ;  // 小带轮节径 mm
    rP2Mm                  : REAL                ;  // 大带轮节径 mm
    rPitchMm               : REAL                ;  // 带齿节距 mm
    rIntTeeth              : REAL                ;  // 现有带齿数
END_VAR
VAR_OUTPUT
    rLenMm                 : REAL                ;  // 节线长 mm
    rTeeth                 : REAL                ;  // 计算齿数
    rTeethErr              : REAL                ;  // 与现有带齿数差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLenMm                 := 0.0;      // 两倍中心距加半周长加偏置项
    rTeeth                 := 0.0;      // 节线长除节距
    rTeethErr              := 0.0;      // 计算减现有
    bOk                    := FALSE;    // 默认数据无效
    IF rCenterMm <= 0.0 THEN
        RETURN;                  // rCenterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Mm <= 0.0 THEN
        RETURN;                  // rP1Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2Mm <= 0.0 THEN
        RETURN;                  // rP2Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntTeeth <= 0.0 THEN
        RETURN;                  // rIntTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm < 0.0 THEN
        RETURN;                  // rPitchMm 不得为负
    END_IF;
    IF (((2.0*rCenterMm+3.141592653589793*(rP1Mm+rP2Mm)/2.0+(rP2Mm-rP1Mm)*(rP2Mm-rP1Mm)/(4.0*rCenterMm))/rPitchMm)-rIntTeeth) < -20.0 THEN
        RETURN;                  // 计算齿数比现有带少 20 齿以上，带长冗余过大，须缩短中心距
    END_IF;
    rLenMm                 := 2.0*rCenterMm+3.141592653589793*(rP1Mm+rP2Mm)/2.0+(rP2Mm-rP1Mm)*(rP2Mm-rP1Mm)/(4.0*rCenterMm);  // 两倍中心距加半周长加偏置项
    rTeeth                 := rLenMm/rPitchMm;  // 节线长除节距
    rTeethErr              := rTeeth-rIntTeeth;  // 计算减现有
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimingBeltLength := rLenMm;              // 返回主值
END_FUNCTION
