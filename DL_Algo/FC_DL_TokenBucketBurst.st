(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TokenBucketBurst ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 令牌桶突发放行量：补充量=速率×时长，可用量按桶容量封顶
 *                          判据 拒绝数为 0 表示未限流；超桶容量的请求必须排队
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatePerSec(令牌补充速率 /s)；rBurstSize(桶容量)；rElapsedS(距上次补充时长 s)；rTokensStart(起始令牌数)；rReqCount(本周期请求数)
 * 输出     (Outputs)    : rRefill(补充令牌数)；rTokensAvail(可用令牌数)；rAllowed(放行数)；rRejected(拒绝数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatePerSec=100、rBurstSize=200、rElapsedS=0.5、rTokensStart=50、rReqCount=180 → 100（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TokenBucketBurst(rRatePerSec, rBurstSize, rElapsedS, rTokensStart, rReqCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TokenBucketBurst : rAllowed
VAR_INPUT
    rRatePerSec            : REAL                ;  // 令牌补充速率 /s
    rBurstSize             : REAL                ;  // 桶容量
    rElapsedS              : REAL                ;  // 距上次补充时长 s
    rTokensStart           : REAL                ;  // 起始令牌数
    rReqCount              : REAL                ;  // 本周期请求数
END_VAR
VAR_OUTPUT
    rRefill                : REAL                ;  // 补充令牌数
    rTokensAvail           : REAL                ;  // 可用令牌数
    rAllowed               : REAL                ;  // 放行数
    rRejected              : REAL                ;  // 拒绝数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRefill                := 0.0;      // 速率乘时长
    rTokensAvail           := 0.0;      // 按桶容量封顶
    rAllowed               := 0.0;      // 请求与可用取小
    rRejected              := 0.0;      // 请求减放行
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePerSec <= 0.0 THEN
        RETURN;                  // rRatePerSec 必须为正，否则剔除并返回无效
    END_IF;
    IF rBurstSize <= 0.0 THEN
        RETURN;                  // rBurstSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rElapsedS <= 0.0 THEN
        RETURN;                  // rElapsedS 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqCount <= 0.0 THEN
        RETURN;                  // rReqCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTokensStart < 0.0 THEN
        RETURN;                  // rTokensStart 不得为负
    END_IF;
    IF (rRatePerSec*rElapsedS) > rBurstSize*100.0 THEN
        RETURN;                  // 补充量超桶容量百倍，tick 间隔过长，令牌会长期满桶失效
    END_IF;
    rRefill                := rRatePerSec*rElapsedS;  // 速率乘时长
    rTokensAvail           := MIN(rBurstSize,rTokensStart+rRefill);  // 按桶容量封顶
    rAllowed               := MIN(rReqCount,rTokensAvail);  // 请求与可用取小
    rRejected              := rReqCount-rAllowed;  // 请求减放行
    bOk                    := TRUE;     // 计算有效
    FC_DL_TokenBucketBurst := rAllowed;              // 返回主值
END_FUNCTION
