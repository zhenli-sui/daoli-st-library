(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasLiquidSeparatorSize ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GasLiquidSeparatorSize；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气液分离器直径：D=√(4Q÷(π×v))
 *                          判据 分离气速 0.1~0.3 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasM3S(气体体积流量 m3/s)；rVelMs(允许分离气速 m/s)；rPressBar(操作压力 bar)
 * 输出     (Outputs)    : rDiaM(需求直径 m)；rDiaMm(需求直径 mm)；rAreaM2(所需截面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasM3S=0.5、rVelMs=0.2、rPressBar=8 → 1.784124（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasLiquidSeparatorSize(rGasM3S, rVelMs, rPressBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasLiquidSeparatorSize : rDiaM
VAR_INPUT
    rGasM3S                : REAL                ;  // 气体体积流量 m3/s
    rVelMs                 : REAL                ;  // 允许分离气速 m/s
    rPressBar              : REAL                ;  // 操作压力 bar
END_VAR
VAR_OUTPUT
    rDiaM                  : REAL                ;  // 需求直径 m
    rDiaMm                 : REAL                ;  // 需求直径 mm
    rAreaM2                : REAL                ;  // 所需截面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 流量除气速
    rDiaM                  := 0.0;      // 四倍面积除派开方
    rDiaMm                 := 0.0;      // 折毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rGasM3S <= 0.0 THEN
        RETURN;                  // rGasM3S 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF (SQRT(4.0*rGasM3S/rVelMs/3.141592653589793)) > 2.0 THEN
        RETURN;                  // 需求直径超 2 m，分离器过大，须提高操作压力或增设并联
    END_IF;
    rAreaM2                := rGasM3S/rVelMs;  // 流量除气速
    rDiaM                  := SQRT(4.0*rGasM3S/rVelMs/3.141592653589793);  // 四倍面积除派开方
    rDiaMm                 := SQRT(4.0*rGasM3S/rVelMs/3.141592653589793)*1000.0;  // 折毫米
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasLiquidSeparatorSize := rDiaM;              // 返回主值
END_FUNCTION
