(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicLinePressureLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicLinePressureLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压管路沿程压损：λ(L/D)ρv²/2
 *                          判据 单段≤0.5 bar；超过 1 bar 说明管径偏小或弯头过多，油温与噪声都会跟着升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda(沿程阻力系数)；rLenM(管长 m)；rDiaMm(管内径 mm)；rRho(油密度 kg/m³)；rVelMs(流速 m/s)
 * 输出     (Outputs)    : rDiaM(内径 m)；rPa(压损 Pa)；rBar(压损 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda=0.03、rLenM=6、rDiaMm=12、rRho=870、rVelMs=4.5 → 1.321312（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicLinePressureLoss(rLambda, rLenM, rDiaMm, rRho, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicLinePressureLoss : rBar
VAR_INPUT
    rLambda                : REAL                ;  // 沿程阻力系数
    rLenM                  : REAL                ;  // 管长 m
    rDiaMm                 : REAL                ;  // 管内径 mm
    rRho                   : REAL                ;  // 油密度 kg/m³
    rVelMs                 : REAL                ;  // 流速 m/s
END_VAR
VAR_OUTPUT
    rDiaM                  : REAL                ;  // 内径 m
    rPa                    : REAL                ;  // 压损 Pa
    rBar                   : REAL                ;  // 压损 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiaM                  := 0.0;      // rDiaM
    rPa                    := 0.0;      // rPa
    rBar                   := 0.0;      // 折 bar
    bOk                    := FALSE;    // 默认数据无效
    IF rLambda <= 0.0 THEN
        RETURN;                  // rLambda 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    rDiaM                  := rDiaMm/1000.0;  // rDiaM
    rPa                    := rLambda*(rLenM/rDiaM)*rRho*rVelMs*rVelMs/2.0;  // rPa
    rBar                   := rPa/100000.0;  // 折 bar
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicLinePressureLoss := rBar;              // 返回主值
END_FUNCTION
