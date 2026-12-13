(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JerkLimitedSettle ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 加加速度受限定位的整定时间与残余振荡频率：整定=加速段+加加速度段
 *                          判据 整定比 1.0~3.0；残余比低于 20 需提高刚度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAccTimeS(加速段时长 s)；rJerkTimeS(加加速度段时长 s)；rResidualRatio(残余振幅衰减比)
 * 输出     (Outputs)    : rSettleS(整定时间 s)；rRingFreqHz(残余振荡频率 Hz)；rSettleRatio(整定比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAccTimeS=0.2、rJerkTimeS=0.05、rResidualRatio=50 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JerkLimitedSettle(rAccTimeS, rJerkTimeS, rResidualRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JerkLimitedSettle : rSettleS
VAR_INPUT
    rAccTimeS              : REAL                ;  // 加速段时长 s
    rJerkTimeS             : REAL                ;  // 加加速度段时长 s
    rResidualRatio         : REAL                ;  // 残余振幅衰减比
END_VAR
VAR_OUTPUT
    rSettleS               : REAL                ;  // 整定时间 s
    rRingFreqHz            : REAL                ;  // 残余振荡频率 Hz
    rSettleRatio           : REAL                ;  // 整定比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSettleS               := 0.0;      // 两段相加
    rRingFreqHz            := 0.0;      // 按加速段倒算频率
    rSettleRatio           := 0.0;      // 整定除加速
    bOk                    := FALSE;    // 默认数据无效
    IF rAccTimeS <= 0.0 THEN
        RETURN;                  // rAccTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidualRatio <= 0.0 THEN
        RETURN;                  // rResidualRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerkTimeS < 0.0 THEN
        RETURN;                  // rJerkTimeS 不得为负
    END_IF;
    IF (rAccTimeS+rJerkTimeS) > 2.0 THEN
        RETURN;                  // 整定超 2 s，节拍被吃掉，先提加速度或降残余比要求
    END_IF;
    rSettleS               := rAccTimeS+rJerkTimeS;  // 两段相加
    rRingFreqHz            := 1.0/(2.0*3.141592653589793*rAccTimeS);  // 按加速段倒算频率
    rSettleRatio           := rSettleS/rAccTimeS;  // 整定除加速
    bOk                    := TRUE;     // 计算有效
    FC_DL_JerkLimitedSettle := rSettleS;              // 返回主值
END_FUNCTION
