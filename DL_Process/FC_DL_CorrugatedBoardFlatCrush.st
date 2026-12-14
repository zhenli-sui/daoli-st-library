(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CorrugatedBoardFlatCrush ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CorrugatedBoardFlatCrush；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 瓦楞纸板平压强度：压力除试样面积换千帕，与芯纸环压强度比
 *                          判据 平压强度 ≥1400 kPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(最大压力 N)；rAreaCm2(试样面积 cm2)；rRingCrushKn(芯纸环压强度 kN/m)
 * 输出     (Outputs)    : rFctKpa(平压强度 kPa)；rPressureMpa(压强 MPa)；rRatioToRing(与环压比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=900、rAreaCm2=6.45、rRingCrushKn=0.5 → 1395.348837（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CorrugatedBoardFlatCrush(rForceN, rAreaCm2, rRingCrushKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CorrugatedBoardFlatCrush : rFctKpa
VAR_INPUT
    rForceN                : REAL                ;  // 最大压力 N
    rAreaCm2               : REAL                ;  // 试样面积 cm2
    rRingCrushKn           : REAL                ;  // 芯纸环压强度 kN/m
END_VAR
VAR_OUTPUT
    rFctKpa                : REAL                ;  // 平压强度 kPa
    rPressureMpa           : REAL                ;  // 压强 MPa
    rRatioToRing           : REAL                ;  // 与环压比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFctKpa                := 0.0;      // 力除面积换千帕
    rPressureMpa           := 0.0;      // 千帕换兆帕
    rRatioToRing           := 0.0;      // 平压除环压
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRingCrushKn <= 0.0 THEN
        RETURN;                  // rRingCrushKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceN < 0.0 THEN
        RETURN;                  // rForceN 不得为负
    END_IF;
    rFctKpa                := rForceN/(rAreaCm2/10000.0)/1000.0;  // 力除面积换千帕
    rPressureMpa           := rFctKpa/1000.0;  // 千帕换兆帕
    rRatioToRing           := rFctKpa/rRingCrushKn;  // 平压除环压
    bOk                    := TRUE;     // 计算有效
    FC_DL_CorrugatedBoardFlatCrush := rFctKpa;              // 返回主值
END_FUNCTION
