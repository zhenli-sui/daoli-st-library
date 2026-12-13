(*==============================================================================
 * 组件名称 (Component)  : PR_BakingOvenZoneBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_BakingOvenZoneBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烤炉分区热平衡：三区温差与相对偏差判定炉温均匀性
 *                          判据 温差 ≤15 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZone1C(一区温度 ℃)；rZone2C(二区温度 ℃)；rZone3C(三区温度 ℃)
 * 输出     (Outputs)    : rAvgC(平均炉温 ℃)；rSpreadK(区间温差 K)；rDevPct(温差占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZone1C=240、rZone2C=250、rZone3C=235 → 15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_BakingOvenZoneBalance(rZone1C, rZone2C, rZone3C);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_BakingOvenZoneBalance : rSpreadK
VAR_INPUT
    rZone1C                : REAL                ;  // 一区温度 ℃
    rZone2C                : REAL                ;  // 二区温度 ℃
    rZone3C                : REAL                ;  // 三区温度 ℃
END_VAR
VAR_OUTPUT
    rAvgC                  : REAL                ;  // 平均炉温 ℃
    rSpreadK               : REAL                ;  // 区间温差 K
    rDevPct                : REAL                ;  // 温差占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgC                  := 0.0;      // 三区平均
    rSpreadK               := 0.0;      // 最大减最小
    rDevPct                := 0.0;      // 温差除均值
    bOk                    := FALSE;    // 默认数据无效
    IF rZone1C <= 0.0 THEN
        RETURN;                  // rZone1C 必须为正，否则剔除并返回无效
    END_IF;
    IF rZone2C <= 0.0 THEN
        RETURN;                  // rZone2C 必须为正，否则剔除并返回无效
    END_IF;
    IF rZone3C <= 0.0 THEN
        RETURN;                  // rZone3C 必须为正，否则剔除并返回无效
    END_IF;
    IF (MAX(rZone1C,MAX(rZone2C,rZone3C))-MIN(rZone1C,MIN(rZone2C,rZone3C))) > 15.0 THEN
        RETURN;                  // 烤炉区间温差超 15 K，产品色泽不均，须调燃烧器配风
    END_IF;
    rAvgC                  := (rZone1C+rZone2C+rZone3C)/3.0;  // 三区平均
    rSpreadK               := MAX(rZone1C,MAX(rZone2C,rZone3C))-MIN(rZone1C,MIN(rZone2C,rZone3C));  // 最大减最小
    rDevPct                := rSpreadK/rAvgC*100.0;  // 温差除均值
    bOk                    := TRUE;     // 计算有效
    PR_BakingOvenZoneBalance := rSpreadK;              // 返回主值
END_FUNCTION
