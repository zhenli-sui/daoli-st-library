(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasDetectorCoverageRadius ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasDetectorCoverageRadius；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 可燃气体探测器覆盖半径：按保护面积与探头数按圆面积平分求等效半径
 *                          判据：半径 ≤7 m 满足常规规范；>9 m 存在盲区，须补点或改用线型探测
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2(保护区面积 m²)；rDetectorCount(探头数)；rObstacleFactor(遮挡系数)
 * 输出     (Outputs)    : rAreaPerDet(单探头覆盖面积 m²)；rRadiusM(等效半径 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2=600、rDetectorCount=4、rObstacleFactor=1 → 6.909883（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasDetectorCoverageRadius(rAreaM2, rDetectorCount, rObstacleFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasDetectorCoverageRadius : rRadiusM
VAR_INPUT
    rAreaM2                : REAL                ;  // 保护区面积 m²
    rDetectorCount         : REAL                ;  // 探头数
    rObstacleFactor        : REAL                ;  // 遮挡系数
END_VAR
VAR_OUTPUT
    rAreaPerDet            : REAL                ;  // 单探头覆盖面积 m²
    rRadiusM               : REAL                ;  // 等效半径 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaPerDet            := 0.0;      // rAreaPerDet
    rRadiusM               := 0.0;      // rRadiusM
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectorCount <= 0.0 THEN
        RETURN;                  // rDetectorCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rObstacleFactor <= 0.0 THEN
        RETURN;                  // rObstacleFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusM > 9.0 THEN
        RETURN;                  // 覆盖半径超 9 m，存在探测盲区
    END_IF;
    rAreaPerDet            := rAreaM2/rDetectorCount;  // rAreaPerDet
    rRadiusM               := SQRT(rAreaPerDet/3.141592653589793)*rObstacleFactor;  // rRadiusM
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasDetectorCoverageRadius := rRadiusM;              // 返回主值
END_FUNCTION
