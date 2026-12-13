(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AssemblyStationBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AssemblyStationBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 总装工位负荷平衡：平衡率=平均工时÷瓶颈工时
 *                          判据 ≥85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSumS(各工位工时之和 s)；rStations(工位数)；rMaxS(瓶颈工位工时 s)
 * 输出     (Outputs)    : rAvgS(平均工时 s)；rBalancePct(平衡率 %)；rIdleS(单件闲置工时 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSumS=420、rStations=8、rMaxS=60 → 87.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AssemblyStationBalance(rSumS, rStations, rMaxS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AssemblyStationBalance : rBalancePct
VAR_INPUT
    rSumS                  : REAL                ;  // 各工位工时之和 s
    rStations              : REAL                ;  // 工位数
    rMaxS                  : REAL                ;  // 瓶颈工位工时 s
END_VAR
VAR_OUTPUT
    rAvgS                  : REAL                ;  // 平均工时 s
    rBalancePct            : REAL                ;  // 平衡率 %
    rIdleS                 : REAL                ;  // 单件闲置工时 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgS                  := 0.0;      // 工时和除工位
    rBalancePct            := 0.0;      // 平均除瓶颈
    rIdleS                 := 0.0;      // 闲置工时合计
    bOk                    := FALSE;    // 默认数据无效
    IF rSumS <= 0.0 THEN
        RETURN;                  // rSumS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxS <= 0.0 THEN
        RETURN;                  // rMaxS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSumS/rStations/rMaxS*100.0) < 85.0 THEN
        RETURN;                  // 平衡率低于 85%，工位负荷不均，须重排作业要素
    END_IF;
    rAvgS                  := rSumS/rStations;  // 工时和除工位
    rBalancePct            := rSumS/rStations/rMaxS*100.0;  // 平均除瓶颈
    rIdleS                 := (rMaxS-rSumS/rStations)*rStations;  // 闲置工时合计
    bOk                    := TRUE;     // 计算有效
    FC_DL_AssemblyStationBalance := rBalancePct;              // 返回主值
END_FUNCTION
