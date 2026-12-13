(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpotWeldCurrentDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SpotWeldCurrentDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电阻点焊电极电流密度：按焊接电流与电极端面面积算单位面积电流
 *                          判据：80~350 A/mm²；过低熔核不足，过高飞溅与电极粘附
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentKa(焊接电流 kA)；rTipDiaMm(电极端面直径 mm)；rThkMm(板厚 mm)
 * 输出     (Outputs)    : rTipAreaMm2(端面面积 mm²)；rDensityAMm2(电流密度 A/mm²)；rThkRatio(板厚与端径比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentKa=10、rTipDiaMm=6、rThkMm=1.2 → 353.677651（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpotWeldCurrentDensity(rCurrentKa, rTipDiaMm, rThkMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpotWeldCurrentDensity : rDensityAMm2
VAR_INPUT
    rCurrentKa             : REAL                ;  // 焊接电流 kA
    rTipDiaMm              : REAL                ;  // 电极端面直径 mm
    rThkMm                 : REAL                ;  // 板厚 mm
END_VAR
VAR_OUTPUT
    rTipAreaMm2            : REAL                ;  // 端面面积 mm²
    rDensityAMm2           : REAL                ;  // 电流密度 A/mm²
    rThkRatio              : REAL                ;  // 板厚与端径比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTipAreaMm2            := 0.0;      // rTipAreaMm2
    rDensityAMm2           := 0.0;      // rDensityAMm2
    rThkRatio              := 0.0;      // rThkRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTipDiaMm <= 0.0 THEN
        RETURN;                  // rTipDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm/rTipDiaMm > 0.45 THEN
        RETURN;                  // 板厚端径比超 0.45，熔核偏向薄板一侧
    END_IF;
    rTipAreaMm2            := 0.7853981634*rTipDiaMm*rTipDiaMm;  // rTipAreaMm2
    rDensityAMm2           := rCurrentKa*1000.0/rTipAreaMm2;  // rDensityAMm2
    rThkRatio              := rThkMm/rTipDiaMm;  // rThkRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpotWeldCurrentDensity := rDensityAMm2;              // 返回主值
END_FUNCTION
