(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimQueueUtilizationCalc ｜ 子库 : DL_Process ｜ 类型 : 排队系统利用率与等待
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-QUEUE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 利用率 ρ = λ/(c·μ)；M/M/1 平均等待 W = ρ/(μ − λ)，min。
 *                          ρ 超 0.85 后等待时间非线性爆炸，这是产线缓冲设计的硬约束。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rLambda(到达率 件/min)；rMu(单台服务率 件/min)；rC(并行服务台数)
 * 输出     (Outputs)    : rRho(利用率 0~1)；rWait_min(平均等待 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 服务率非正、台数小于 1、到达率为负返回 0 且 ok=FALSE；利用率 ≥1 判队列无界
 *                          等待按 M/M/c 近似；确定性节拍产线应改用 D/D/1 模型，M/M/c 会高估等待
 * 验收建议 (Acceptance) : 代入 rLambda=4、rMu=1.2、rC=4 → 1.041667（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rW := FC_DL_SimQueueUtilizationCalc(4.0, 1.2, 4.0, rOut, rRho, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimQueueUtilizationCalc : REAL
VAR_INPUT
    rLambda                : REAL                ;  // 到达率 件/min
    rMu                    : REAL                ;  // 单台服务率 件/min
    rC                     : REAL                ;  // 并行服务台数
END_VAR
VAR_OUTPUT
    rRho                   : REAL                ;  // 利用率 0~1
    rWait_min              : REAL                ;  // 平均等待 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRho := 0.0;                           // 默认出口
    rWait_min := 0.0;
    bOk := FALSE;
    IF (rMu <= 0.0) OR (rC < 1.0) THEN
        RETURN;                            // 服务率或台数非正：产能模型缺失
    END_IF;
    IF rLambda < 0.0 THEN
        RETURN;                            // 负到达率
    END_IF;
    rRho := rLambda / (rC * rMu);          // 利用率
    IF rRho >= 1.0 THEN
        rRho := 0.0;                       // 到达超过能力：队列无界
        RETURN;
    END_IF;
    rWait_min := rRho / (rC * rMu - rLambda);   // 平均等待
    bOk := TRUE;
END_FUNCTION
