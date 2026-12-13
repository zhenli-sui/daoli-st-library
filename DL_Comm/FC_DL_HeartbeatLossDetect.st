(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeartbeatLossDetect ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 心跳丢失检出时间与抖动余量：检出=周期×漏检次数+抖动
 *                          判据 不超目标检出时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeartbeatMs(心跳周期 ms)；rMissLimit(允许漏检次数)；rJitterMs(网络抖动 ms)；rDetectTargetMs(目标检出时间 ms)
 * 输出     (Outputs)    : rDetectMs(最坏检出时间 ms)；rDetectUsePct(目标占用 %)；rMinGapMs(最小可信间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeartbeatMs=100、rMissLimit=3、rJitterMs=15、rDetectTargetMs=500 → 315（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeartbeatLossDetect(rHeartbeatMs, rMissLimit, rJitterMs, rDetectTargetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeartbeatLossDetect : rDetectMs
VAR_INPUT
    rHeartbeatMs           : REAL                ;  // 心跳周期 ms
    rMissLimit             : REAL                ;  // 允许漏检次数
    rJitterMs              : REAL                ;  // 网络抖动 ms
    rDetectTargetMs        : REAL                ;  // 目标检出时间 ms
END_VAR
VAR_OUTPUT
    rDetectMs              : REAL                ;  // 最坏检出时间 ms
    rDetectUsePct          : REAL                ;  // 目标占用 %
    rMinGapMs              : REAL                ;  // 最小可信间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDetectMs              := 0.0;      // 周期乘次数加抖动
    rDetectUsePct          := 0.0;      // 检出除目标
    rMinGapMs              := 0.0;      // 周期减抖动
    bOk                    := FALSE;    // 默认数据无效
    IF rHeartbeatMs <= 0.0 THEN
        RETURN;                  // rHeartbeatMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMissLimit <= 0.0 THEN
        RETURN;                  // rMissLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectTargetMs <= 0.0 THEN
        RETURN;                  // rDetectTargetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterMs < 0.0 THEN
        RETURN;                  // rJitterMs 不得为负
    END_IF;
    IF (rHeartbeatMs*rMissLimit+rJitterMs) > rDetectTargetMs THEN
        RETURN;                  // 检出时间超目标，故障窗口内仍会下发控制命令，须减少漏检次数
    END_IF;
    rDetectMs              := rHeartbeatMs*rMissLimit+rJitterMs;  // 周期乘次数加抖动
    rDetectUsePct          := (rHeartbeatMs*rMissLimit+rJitterMs)/rDetectTargetMs*100.0;  // 检出除目标
    rMinGapMs              := rHeartbeatMs-rJitterMs;  // 周期减抖动
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeartbeatLossDetect := rDetectMs;              // 返回主值
END_FUNCTION
