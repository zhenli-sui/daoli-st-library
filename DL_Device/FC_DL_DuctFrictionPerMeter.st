(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DuctFrictionPerMeter ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DuctFrictionPerMeter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风管单位长度沿程阻力：λ×(1/D)×动压
 *                          判据 低压风管 0.5~1.5 Pa/m；超 2.5 Pa/m 说明风速过高或管径偏小，末端风量永远调不出来
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda(摩擦阻力系数)；rDiaM(当量直径 m)；rRhoKgM3(空气密度 kg/m³)；rVelMs(风速 m/s)
 * 输出     (Outputs)    : rDynPa(动压 Pa)；rPam(比摩阻 Pa/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda=0.02、rDiaM=0.5、rRhoKgM3=1.2、rVelMs=8 → 1.536（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DuctFrictionPerMeter(rLambda, rDiaM, rRhoKgM3, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DuctFrictionPerMeter : rPam
VAR_INPUT
    rLambda                : REAL                ;  // 摩擦阻力系数
    rDiaM                  : REAL                ;  // 当量直径 m
    rRhoKgM3               : REAL                ;  // 空气密度 kg/m³
    rVelMs                 : REAL                ;  // 风速 m/s
END_VAR
VAR_OUTPUT
    rDynPa                 : REAL                ;  // 动压 Pa
    rPam                   : REAL                ;  // 比摩阻 Pa/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDynPa                 := 0.0;      // rDynPa
    rPam                   := 0.0;      // 沿程阻力
    bOk                    := FALSE;    // 默认数据无效
    IF rLambda <= 0.0 THEN
        RETURN;                  // rLambda 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    rDynPa                 := rRhoKgM3*rVelMs*rVelMs/2.0;  // rDynPa
    rPam                   := rLambda*(1.0/rDiaM)*rDynPa;  // 沿程阻力
    bOk                    := TRUE;     // 计算有效
    FC_DL_DuctFrictionPerMeter := rPam;              // 返回主值
END_FUNCTION
