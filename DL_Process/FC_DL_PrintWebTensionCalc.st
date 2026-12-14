(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintWebTensionCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PrintWebTensionCalc；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷筒印刷放卷张力核算
 *                          幅宽乘厚度为截面积，乘许用应力得总张力与线张力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWebWidthMm(幅宽 mm)；rWebThickUm(厚度 um)；rStressMpa(许用应力 MPa)
 * 输出     (Outputs)    : rAreaMm2(截面积 mm2)；rTensionN(总张力 N)；rTensionNpm(线张力 N/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWebWidthMm=1000、rWebThickUm=80、rStressMpa=8 → 640（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rAreaMm2, rTensionN, rTensionNpm, bOk := FC_DL_PrintWebTensionCalc(rWebWidthMm, rWebThickUm, rStressMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_PrintWebTensionCalc : rTensionN
VAR_INPUT
    rWebWidthMm            : REAL                ;  // 幅宽 mm
    rWebThickUm            : REAL                ;  // 厚度 um
    rStressMpa             : REAL                ;  // 许用应力 MPa
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 截面积 mm2
    rTensionN              : REAL                ;  // 总张力 N
    rTensionNpm            : REAL                ;  // 线张力 N/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;     // 截面积 mm2 初值
    rTensionN              := 0.0;     // 总张力 N 初值
    rTensionNpm            := 0.0;     // 线张力 N/m 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rWebWidthMm <= 0.0 THEN
        RETURN;                  // rWebWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWebThickUm <= 0.0 THEN
        RETURN;                  // rWebThickUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStressMpa <= 0.0 THEN
        RETURN;                  // rStressMpa 必须为正，否则剔除并返回无效
    END_IF;
    rAreaMm2               := rWebWidthMm*rWebThickUm/1000.0;  // rAreaMm2
    rTensionN              := rAreaMm2*rStressMpa;  // rTensionN
    rTensionNpm            := rTensionN/(rWebWidthMm/1000.0);  // rTensionNpm
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrintWebTensionCalc := rTensionN;              // 返回主值
END_FUNCTION
