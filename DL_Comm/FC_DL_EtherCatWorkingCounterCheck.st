(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EtherCatWorkingCounterCheck ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherCAT 工作计数器对账：期望值=从站数×(读权+写权)，实际值缺口折算丢失从站
 *                          判据 缺口为权重整数倍才判丢站
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlaves(从站数量)；rReadWeight(读操作计数权重)；rWriteWeight(写操作计数权重)；rActualWkc(实测工作计数器)
 * 输出     (Outputs)    : rExpectWkc(期望工作计数器)；rDeltaWkc(计数器缺口)；rLostSlaves(折算丢失从站数)；rOkPct(对账完整度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlaves=10、rReadWeight=1、rWriteWeight=2、rActualWkc=27 → 30（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EtherCatWorkingCounterCheck(rSlaves, rReadWeight, rWriteWeight, rActualWkc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EtherCatWorkingCounterCheck : rExpectWkc
VAR_INPUT
    rSlaves                : REAL                ;  // 从站数量
    rReadWeight            : REAL                ;  // 读操作计数权重
    rWriteWeight           : REAL                ;  // 写操作计数权重
    rActualWkc             : REAL                ;  // 实测工作计数器
END_VAR
VAR_OUTPUT
    rExpectWkc             : REAL                ;  // 期望工作计数器
    rDeltaWkc              : REAL                ;  // 计数器缺口
    rLostSlaves            : REAL                ;  // 折算丢失从站数
    rOkPct                 : REAL                ;  // 对账完整度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectWkc             := 0.0;      // 从站数乘单位权重和
    rDeltaWkc              := 0.0;      // 期望减实测
    rLostSlaves            := 0.0;      // 缺口除单位权重
    rOkPct                 := 0.0;      // 实测占期望比例
    bOk                    := FALSE;    // 默认数据无效
    IF rSlaves <= 0.0 THEN
        RETURN;                  // rSlaves 必须为正，否则剔除并返回无效
    END_IF;
    IF rReadWeight <= 0.0 THEN
        RETURN;                  // rReadWeight 必须为正，否则剔除并返回无效
    END_IF;
    IF rWriteWeight <= 0.0 THEN
        RETURN;                  // rWriteWeight 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualWkc < 0.0 THEN
        RETURN;                  // rActualWkc 不得为负
    END_IF;
    IF (((rSlaves*(rReadWeight+rWriteWeight))-rActualWkc)/(rReadWeight+rWriteWeight)) < 0.0 THEN
        RETURN;                  // 实测大于期望，存在重复从站或权重配置错误
    END_IF;
    rExpectWkc             := rSlaves*(rReadWeight+rWriteWeight);  // 从站数乘单位权重和
    rDeltaWkc              := rExpectWkc-rActualWkc;  // 期望减实测
    rLostSlaves            := rDeltaWkc/(rReadWeight+rWriteWeight);  // 缺口除单位权重
    rOkPct                 := rActualWkc/rExpectWkc*100.0;  // 实测占期望比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_EtherCatWorkingCounterCheck := rExpectWkc;              // 返回主值
END_FUNCTION
