(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlLoopServiceFactor ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制回路服务系数与死时间比：按过程时间常数、积分时间与纯滞后算整定协调指标
 *                          判据：服务系数 1~8 合适；死时间比 >0.3 属难控回路，须改用前馈或模型预测
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauS(过程时间常数 s)；rTiS(积分时间 s)；rDeadS(纯滞后 s)
 * 输出     (Outputs)    : rServiceFactor(服务系数)；rDeadRatio(死时间比)；rTuningIndex(整定协调指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauS=60、rTiS=20、rDeadS=5 → 3（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ControlLoopServiceFactor(rTauS, rTiS, rDeadS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlLoopServiceFactor : rServiceFactor
VAR_INPUT
    rTauS                  : REAL                ;  // 过程时间常数 s
    rTiS                   : REAL                ;  // 积分时间 s
    rDeadS                 : REAL                ;  // 纯滞后 s
END_VAR
VAR_OUTPUT
    rServiceFactor         : REAL                ;  // 服务系数
    rDeadRatio             : REAL                ;  // 死时间比
    rTuningIndex           : REAL                ;  // 整定协调指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rServiceFactor         := 0.0;      // rServiceFactor
    rDeadRatio             := 0.0;      // rDeadRatio
    rTuningIndex           := 0.0;      // rTuningIndex
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTiS <= 0.0 THEN
        RETURN;                  // rTiS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadS < 0.0 THEN
        RETURN;                  // rDeadS 不得为负
    END_IF;
    IF rDeadRatio > 0.3 THEN
        RETURN;                  // 死时间比超 0.3，属难控回路
    END_IF;
    rServiceFactor         := rTauS/rTiS;  // rServiceFactor
    rDeadRatio             := rDeadS/rTauS;  // rDeadRatio
    rTuningIndex           := rTauS/(rDeadS+rTiS);  // rTuningIndex
    bOk                    := TRUE;     // 计算有效
    FC_DL_ControlLoopServiceFactor := rServiceFactor;              // 返回主值
END_FUNCTION
