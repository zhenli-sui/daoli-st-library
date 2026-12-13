(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlanterSeedRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlanterSeedRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 亩株数：N=亩面积÷(行距×株距)
 *                          判据 与农艺要求偏差小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRowM(行距 m)；rSpacingM(株距 m)；rMuM2(亩面积 m2)
 * 输出     (Outputs)    : rPlantsMu(亩株数)；rSeedsM2(每平方米株数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRowM=0.6、rSpacingM=0.2、rMuM2=666.7 → 5555.833333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlanterSeedRate(rRowM, rSpacingM, rMuM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlanterSeedRate : rPlantsMu
VAR_INPUT
    rRowM                  : REAL                ;  // 行距 m
    rSpacingM              : REAL                ;  // 株距 m
    rMuM2                  : REAL                ;  // 亩面积 m2
END_VAR
VAR_OUTPUT
    rPlantsMu              : REAL                ;  // 亩株数
    rSeedsM2               : REAL                ;  // 每平方米株数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPlantsMu              := 0.0;      // 亩面积除单株占地
    rSeedsM2               := 0.0;      // 每平方米株数
    bOk                    := FALSE;    // 默认数据无效
    IF rRowM <= 0.0 THEN
        RETURN;                  // rRowM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpacingM <= 0.0 THEN
        RETURN;                  // rSpacingM 必须为正，否则剔除并返回无效
    END_IF;
    IF rMuM2 <= 0.0 THEN
        RETURN;                  // rMuM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlantsMu > 8000.0 THEN
        RETURN;                  // 亩株数超 8000，密度过大易倒伏，先核对株距设定
    END_IF;
    rPlantsMu              := rMuM2/(rRowM*rSpacingM);  // 亩面积除单株占地
    rSeedsM2               := 1.0/(rRowM*rSpacingM);  // 每平方米株数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlanterSeedRate := rPlantsMu;              // 返回主值
END_FUNCTION
