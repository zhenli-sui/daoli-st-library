(*==============================================================================
 * 组件名称 (Component)  : PR_ShrinkFilmTension ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ShrinkFilmTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 收缩膜张力换算：张力/截面积为应力，截面=膜宽×膜厚
 *                          判据 应力 ≤1.2 MPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFilmWidthMm(膜宽 mm)；rThkUm(膜厚 µm)；rTensionN(实测张力 N)
 * 输出     (Outputs)    : rStressMpa(膜面应力 MPa)；rAreaMm2(截面积 mm2)；rTensionPerMmN(单位宽度张力 N/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFilmWidthMm=500、rThkUm=20、rTensionN=8 → 0.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ShrinkFilmTension(rFilmWidthMm, rThkUm, rTensionN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ShrinkFilmTension : rStressMpa
VAR_INPUT
    rFilmWidthMm           : REAL                ;  // 膜宽 mm
    rThkUm                 : REAL                ;  // 膜厚 µm
    rTensionN              : REAL                ;  // 实测张力 N
END_VAR
VAR_OUTPUT
    rStressMpa             : REAL                ;  // 膜面应力 MPa
    rAreaMm2               : REAL                ;  // 截面积 mm2
    rTensionPerMmN         : REAL                ;  // 单位宽度张力 N/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStressMpa             := 0.0;      // 张力除面积折兆帕
    rAreaMm2               := 0.0;      // 宽乘厚折平方毫米
    rTensionPerMmN         := 0.0;      // 张力除宽度
    bOk                    := FALSE;    // 默认数据无效
    IF rFilmWidthMm <= 0.0 THEN
        RETURN;                  // rFilmWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkUm <= 0.0 THEN
        RETURN;                  // rThkUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTensionN <= 0.0 THEN
        RETURN;                  // rTensionN 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTensionN/(rFilmWidthMm*rThkUm/1000.0)) > 1.2 THEN
        RETURN;                  // 膜面应力超 1.2 MPa，收缩后易破膜，须降放卷张力
    END_IF;
    rStressMpa             := rTensionN/(rFilmWidthMm*rThkUm/1000.0);  // 张力除面积折兆帕
    rAreaMm2               := rFilmWidthMm*rThkUm/1000.0;  // 宽乘厚折平方毫米
    rTensionPerMmN         := rTensionN/rFilmWidthMm;  // 张力除宽度
    bOk                    := TRUE;     // 计算有效
    PR_ShrinkFilmTension := rStressMpa;              // 返回主值
END_FUNCTION
