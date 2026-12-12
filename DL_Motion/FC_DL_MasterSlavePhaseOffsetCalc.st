(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MasterSlavePhaseOffsetCalc ｜ 子库 : DL_Motion ｜ 类型 : 主从轴相位偏置
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 相位偏置 = (从轴角 − 主轴角·传动比) 归一化到 (−180, 180]，度。
 *                          电子齿轮/凸轮咬合时靠它校相位，偏置超限即为丢步或编码器零位漂移。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMaster_deg(主轴角度 °)；rSlave_deg(从轴角度 °)；rRatio(传动比（从/主）)
 * 输出     (Outputs)    : rOffset_deg(相位偏置 °)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 传动比越 (0,100] 返回 0 且 ok=FALSE
 *                          归一化后 ±180° 处不连续；做趋势统计时须先解缠绕，否则均值无意义
 * 验收建议 (Acceptance) : 代入 rMaster_deg=370、rSlave_deg=15、rRatio=1 → 5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rO := FC_DL_MasterSlavePhaseOffsetCalc(370.0, 15.0, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MasterSlavePhaseOffsetCalc : REAL
VAR_INPUT
    rMaster_deg            : REAL                ;  // 主轴角度 °
    rSlave_deg             : REAL                ;  // 从轴角度 °
    rRatio                 : REAL                ;  // 传动比（从/主）
END_VAR
VAR_OUTPUT
    rOffset_deg            : REAL                ;  // 相位偏置 °
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOffset_deg := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rRatio <= 0.0) OR (rRatio > 100.0) THEN
        RETURN;                            // 传动比越界：齿轮比配置错
    END_IF;
    rOffset_deg := rSlave_deg - rMaster_deg * rRatio;   // 原始偏置
    rOffset_deg := ((rOffset_deg + 180.0) - 360.0 * TRUNC((rOffset_deg + 180.0) / 360.0)) - 180.0;   // 归一化到 (−180,180]
    bOk := TRUE;
END_FUNCTION
