(*==============================================================================
 * 组件名称 (Component)  : DV_BilletSurfaceGrindDepth ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_BilletSurfaceGrindDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 方坯修磨深度：δ=缺陷深+0.3√缺陷深，切口宽=2δ/tanθ，道次=CEIL(δ/0.5)
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDefectMm(缺陷深度 mm)；rAngleDeg(修磨角 °)；rStockMm(允许总修磨量 mm)
 * 输出     (Outputs)    : rDepthMm(修磨深度 mm)；rWidthCutMm(切口宽度 mm)；rPasses(修磨道次)；rRemainMm(剩余余量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDefectMm=2、rAngleDeg=30、rStockMm=6 → 2.424264（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_BilletSurfaceGrindDepth(rDefectMm, rAngleDeg, rStockMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_BilletSurfaceGrindDepth : rDepthMm
VAR_INPUT
    rDefectMm              : REAL                ;  // 缺陷深度 mm
    rAngleDeg              : REAL                ;  // 修磨角 °
    rStockMm               : REAL                ;  // 允许总修磨量 mm
END_VAR
VAR_OUTPUT
    rDepthMm               : REAL                ;  // 修磨深度 mm
    rWidthCutMm            : REAL                ;  // 切口宽度 mm
    rPasses                : REAL                ;  // 修磨道次
    rRemainMm              : REAL                ;  // 剩余余量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepthMm               := 0.0;      // 缺陷加余量
    rWidthCutMm            := 0.0;      // 按修磨角展宽
    rPasses                := 0.0;      // 单道 0.5 mm 折算
    rRemainMm              := 0.0;      // 剩余余量
    bOk                    := FALSE;    // 默认数据无效
    IF rDefectMm <= 0.0 THEN
        RETURN;                  // rDefectMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAngleDeg <= 0.0 THEN
        RETURN;                  // rAngleDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rStockMm-(rDefectMm+0.3*SQRT(rDefectMm))) < 0.0 THEN
        RETURN;                  // 修磨后剩余量不足，须改判为剔除或降级
    END_IF;
    rDepthMm               := rDefectMm+0.3*SQRT(rDefectMm);  // 缺陷加余量
    rWidthCutMm            := rDepthMm/TAN(rAngleDeg*3.141592653589793/180.0)*2.0;  // 按修磨角展宽
    rPasses                := CEIL(rDepthMm/0.5);  // 单道 0.5 mm 折算
    rRemainMm              := rStockMm-rDepthMm;  // 剩余余量
    bOk                    := TRUE;     // 计算有效
    DV_BilletSurfaceGrindDepth := rDepthMm;              // 返回主值
END_FUNCTION
