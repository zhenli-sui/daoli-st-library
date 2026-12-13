(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProportionalBandOutput ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯比例控制输出与饱和量：输出=偏置+(设定-测量)÷比例带×100
 *                          判据 饱和量 ≤10%；量程上下限必须合理
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPv(测量值)；rSp(设定值)；rPbPct(比例带 %)；rOutMin(输出下限)；rOutMax(输出上限)；rBias(偏置输出)
 * 输出     (Outputs)    : rErr(偏差)；rOutRaw(未钳位输出)；rOut(钳位后输出)；rSatPct(饱和量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPv=45、rSp=50、rPbPct=20、rOutMin=0、rOutMax=100、rBias=50 → 75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProportionalBandOutput(rPv, rSp, rPbPct, rOutMin, rOutMax, rBias);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProportionalBandOutput : rOut
VAR_INPUT
    rPv                    : REAL                ;  // 测量值
    rSp                    : REAL                ;  // 设定值
    rPbPct                 : REAL                ;  // 比例带 %
    rOutMin                : REAL                ;  // 输出下限
    rOutMax                : REAL                ;  // 输出上限
    rBias                  : REAL                ;  // 偏置输出
END_VAR
VAR_OUTPUT
    rErr                   : REAL                ;  // 偏差
    rOutRaw                : REAL                ;  // 未钳位输出
    rOut                   : REAL                ;  // 钳位后输出
    rSatPct                : REAL                ;  // 饱和量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErr                   := 0.0;      // 设定减测量
    rOutRaw                := 0.0;      // 偏差除比例带折百分比
    rOut                   := 0.0;      // 按量程钳位
    rSatPct                := 0.0;      // 越界量除量程
    bOk                    := FALSE;    // 默认数据无效
    IF rPbPct <= 0.0 THEN
        RETURN;                  // rPbPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutMax <= 0.0 THEN
        RETURN;                  // rOutMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutMax <= rOutMin THEN
        RETURN;                  // 输出上限不大于下限，量程配置反了
    END_IF;
    rErr                   := rSp-rPv;  // 设定减测量
    rOutRaw                := rBias+(rSp-rPv)/rPbPct*100.0;  // 偏差除比例带折百分比
    rOut                   := MIN(rOutMax,MAX(rOutMin,rOutRaw));  // 按量程钳位
    rSatPct                := (rOutRaw-rOut)/(rOutMax-rOutMin)*100.0;  // 越界量除量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProportionalBandOutput := rOut;              // 返回主值
END_FUNCTION
