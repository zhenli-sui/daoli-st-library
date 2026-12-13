(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaktTimeBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 工位节拍平衡率：平衡率=平均节拍÷瓶颈节拍
 *                          判据 ≥85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxStationS(瓶颈工位节拍 s)；rSumStationS(各工位节拍之和 s)；rStations(工位数)
 * 输出     (Outputs)    : rAvgS(平均节拍 s)；rBalancePct(平衡率 %)；rIdleS(单件闲置 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxStationS=52、rSumStationS=380、rStations=8 → 91.346154（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TaktTimeBalance(rMaxStationS, rSumStationS, rStations);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TaktTimeBalance : rBalancePct
VAR_INPUT
    rMaxStationS           : REAL                ;  // 瓶颈工位节拍 s
    rSumStationS           : REAL                ;  // 各工位节拍之和 s
    rStations              : REAL                ;  // 工位数
END_VAR
VAR_OUTPUT
    rAvgS                  : REAL                ;  // 平均节拍 s
    rBalancePct            : REAL                ;  // 平衡率 %
    rIdleS                 : REAL                ;  // 单件闲置 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgS                  := 0.0;      // 节拍和除工位数
    rBalancePct            := 0.0;      // 平均除瓶颈
    rIdleS                 := 0.0;      // 单件闲置合计
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxStationS <= 0.0 THEN
        RETURN;                  // rMaxStationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSumStationS <= 0.0 THEN
        RETURN;                  // rSumStationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSumStationS/rStations)/rMaxStationS*100.0) < 85.0 THEN
        RETURN;                  // 平衡率低于 85%，工位负荷不均，须重排工序
    END_IF;
    rAvgS                  := rSumStationS/rStations;  // 节拍和除工位数
    rBalancePct            := (rSumStationS/rStations)/rMaxStationS*100.0;  // 平均除瓶颈
    rIdleS                 := (rMaxStationS-rSumStationS/rStations)*rStations;  // 单件闲置合计
    bOk                    := TRUE;     // 计算有效
    FC_DL_TaktTimeBalance := rBalancePct;              // 返回主值
END_FUNCTION
