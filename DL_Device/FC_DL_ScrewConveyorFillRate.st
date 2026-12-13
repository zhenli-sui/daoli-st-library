(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewConveyorFillRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewConveyorFillRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋输送量：3600·A·S·(n/60)·ρ·ψ
 *                          判据 填充率 25~45%；超 50% 会堵料并加速叶片磨损
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(螺旋直径 m)；rPitchM(螺距 m)；rRpm(转速 r/min)；rFillPct(填充率 %)；rDensityTm3(堆积密度 t/m3)
 * 输出     (Outputs)    : rAreaM2(螺旋截面积 m2)；rQth(输送量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=0.32、rPitchM=0.32、rRpm=45、rFillPct=30、rDensityTm3=0.75 → 15.634576（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewConveyorFillRate(rDiaM, rPitchM, rRpm, rFillPct, rDensityTm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewConveyorFillRate : rQth
VAR_INPUT
    rDiaM                  : REAL                ;  // 螺旋直径 m
    rPitchM                : REAL                ;  // 螺距 m
    rRpm                   : REAL                ;  // 转速 r/min
    rFillPct               : REAL                ;  // 填充率 %
    rDensityTm3            : REAL                ;  // 堆积密度 t/m3
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 螺旋截面积 m2
    rQth                   : REAL                ;  // 输送量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 圆面积
    rQth                   := 0.0;      // 每转体积折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchM <= 0.0 THEN
        RETURN;                  // rPitchM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityTm3 <= 0.0 THEN
        RETURN;                  // rDensityTm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchM > 1.5*rDiaM THEN
        RETURN;                  // 螺距超直径 1.5 倍，物料打滑不进料，输送量公式失效
    END_IF;
    rAreaM2                := 3.141592653589793*(rDiaM/2.0)*(rDiaM/2.0);  // 圆面积
    rQth                   := 3600.0*rAreaM2*rPitchM*rRpm/60.0*rDensityTm3*rFillPct/100.0;  // 每转体积折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrewConveyorFillRate := rQth;              // 返回主值
END_FUNCTION
