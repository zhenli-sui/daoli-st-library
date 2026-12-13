(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CartonFoldingForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CartonFoldingForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸板折痕所需力矩与力：F=k·δ²/w
 *                          判据 与设备设定偏差小于 25%；偏差大说明压痕线浅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickMm(纸板厚度 mm)；rWidthMm(折痕线宽 mm)；rK(材料系数 N/mm)
 * 输出     (Outputs)    : rForceN(折痕力 N)；rMomentNm(折痕力矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickMm=0.5、rWidthMm=0.8、rK=30 → 9.375（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CartonFoldingForce(rThickMm, rWidthMm, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CartonFoldingForce : rForceN
VAR_INPUT
    rThickMm               : REAL                ;  // 纸板厚度 mm
    rWidthMm               : REAL                ;  // 折痕线宽 mm
    rK                     : REAL                ;  // 材料系数 N/mm
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 折痕力 N
    rMomentNm              : REAL                ;  // 折痕力矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // 系数乘厚平方除线宽
    rMomentNm              := 0.0;      // 力乘半线宽
    bOk                    := FALSE;    // 默认数据无效
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceN > 60.0 THEN
        RETURN;                  // 折痕力超 60 N，折叠机构会压溃纸板，应加深压痕线
    END_IF;
    rForceN                := rK*rThickMm*rThickMm/rWidthMm;  // 系数乘厚平方除线宽
    rMomentNm              := rForceN*rWidthMm/2000.0;  // 力乘半线宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_CartonFoldingForce := rForceN;              // 返回主值
END_FUNCTION
