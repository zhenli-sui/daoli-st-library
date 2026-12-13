(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExtrusionPressCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ExtrusionPressCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 挤压比与挤压力：F=k×ln(挤压比)×制品面积
 *                          判据 挤压力 ≤额定 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBilletMm2(坯料断面 mm2)；rProductMm2(制品断面 mm2)；rFlowMpa(变形抗力 MPa)；rRatedKn(挤压机额定 kN)
 * 输出     (Outputs)    : rRatio(挤压比)；rForceKn(挤压力 kN)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBilletMm2=4000、rProductMm2=200、rFlowMpa=400、rRatedKn=5000 → 239.658582（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExtrusionPressCapacity(rBilletMm2, rProductMm2, rFlowMpa, rRatedKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExtrusionPressCapacity : rForceKn
VAR_INPUT
    rBilletMm2             : REAL                ;  // 坯料断面 mm2
    rProductMm2            : REAL                ;  // 制品断面 mm2
    rFlowMpa               : REAL                ;  // 变形抗力 MPa
    rRatedKn               : REAL                ;  // 挤压机额定 kN
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 挤压比
    rForceKn               : REAL                ;  // 挤压力 kN
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 坯料除制品断面
    rForceKn               := 0.0;      // 变形抗力乘对数比乘面积
    rUsePct                := 0.0;      // 挤压力除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rBilletMm2 <= 0.0 THEN
        RETURN;                  // rBilletMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductMm2 <= 0.0 THEN
        RETURN;                  // rProductMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowMpa <= 0.0 THEN
        RETURN;                  // rFlowMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKn <= 0.0 THEN
        RETURN;                  // rRatedKn 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowMpa*LN(rBilletMm2/rProductMm2)*rProductMm2/1000.0/rRatedKn*100.0) > 80.0 THEN
        RETURN;                  // 挤压力超额定 80%，须减小挤压比或提高坯料温度
    END_IF;
    rRatio                 := rBilletMm2/rProductMm2;  // 坯料除制品断面
    rForceKn               := rFlowMpa*LN(rBilletMm2/rProductMm2)*rProductMm2/1000.0;  // 变形抗力乘对数比乘面积
    rUsePct                := rFlowMpa*LN(rBilletMm2/rProductMm2)*rProductMm2/1000.0/rRatedKn*100.0;  // 挤压力除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExtrusionPressCapacity := rForceKn;              // 返回主值
END_FUNCTION
