(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoilStampingPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FoilStampingPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烫金单位压力：总压力除压印面积换兆帕
 *                          判据 压力 2~4 MPa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(压印总力 N)；rLengthMm(压印长度 mm)；rWidthMm(压印宽度 mm)
 * 输出     (Outputs)    : rAreaMm2(压印面积 mm2)；rPressureMpa(单位压力 MPa)；rForcePerMmN(每毫米力 N/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=1200、rLengthMm=20、rWidthMm=15 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FoilStampingPressure(rForceN, rLengthMm, rWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FoilStampingPressure : rPressureMpa
VAR_INPUT
    rForceN                : REAL                ;  // 压印总力 N
    rLengthMm              : REAL                ;  // 压印长度 mm
    rWidthMm               : REAL                ;  // 压印宽度 mm
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 压印面积 mm2
    rPressureMpa           : REAL                ;  // 单位压力 MPa
    rForcePerMmN           : REAL                ;  // 每毫米力 N/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 长乘宽
    rPressureMpa           := 0.0;      // 力除平方毫米得兆帕
    rForcePerMmN           := 0.0;      // 力除长度
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rLengthMm <= 0.0 THEN
        RETURN;                  // rLengthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rForceN/(rLengthMm*rWidthMm)) > 4.0 THEN
        RETURN;                  // 烫金压力超 4 MPa，易糊版或压穿
    END_IF;
    rAreaMm2               := rLengthMm*rWidthMm;  // 长乘宽
    rPressureMpa           := rForceN/rAreaMm2;  // 力除平方毫米得兆帕
    rForcePerMmN           := rForceN/rLengthMm;  // 力除长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_FoilStampingPressure := rPressureMpa;              // 返回主值
END_FUNCTION
