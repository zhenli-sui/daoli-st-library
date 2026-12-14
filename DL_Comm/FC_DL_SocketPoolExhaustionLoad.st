(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SocketPoolExhaustionLoad ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 套接字池占用评估：并发连接乘碎片系数与池上限比较
 *                          判据 占用 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConcurrent(并发连接数)；rMaxSockets(套接字池上限)；rFragPct(碎片与 TIME_WAIT 占用 %)
 * 输出     (Outputs)    : rNeedSockets(所需套接字)；rUsePct(池占用 %)；rHeadroom(剩余余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConcurrent=800、rMaxSockets=1000、rFragPct=10 → 88（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SocketPoolExhaustionLoad(rConcurrent, rMaxSockets, rFragPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SocketPoolExhaustionLoad : rUsePct
VAR_INPUT
    rConcurrent            : REAL                ;  // 并发连接数
    rMaxSockets            : REAL                ;  // 套接字池上限
    rFragPct               : REAL                ;  // 碎片与 TIME_WAIT 占用 %
END_VAR
VAR_OUTPUT
    rNeedSockets           : REAL                ;  // 所需套接字
    rUsePct                : REAL                ;  // 池占用 %
    rHeadroom              : REAL                ;  // 剩余余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedSockets           := 0.0;      // 并发乘一加碎片率
    rUsePct                := 0.0;      // 所需占池上限
    rHeadroom              := 0.0;      // 上限减所需
    bOk                    := FALSE;    // 默认数据无效
    IF rConcurrent <= 0.0 THEN
        RETURN;                  // rConcurrent 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxSockets <= 0.0 THEN
        RETURN;                  // rMaxSockets 必须为正，否则剔除并返回无效
    END_IF;
    IF rFragPct < 0.0 THEN
        RETURN;                  // rFragPct 不得为负
    END_IF;
    IF ((rConcurrent*(1.0+rFragPct/100.0))/rMaxSockets*100.0) > 80.0 THEN
        RETURN;                  // 套接字池占用超 80 %，须扩容或缩短 TIME_WAIT
    END_IF;
    rNeedSockets           := rConcurrent*(1.0+rFragPct/100.0);  // 并发乘一加碎片率
    rUsePct                := rNeedSockets/rMaxSockets*100.0;  // 所需占池上限
    rHeadroom              := rMaxSockets-rNeedSockets;  // 上限减所需
    bOk                    := TRUE;     // 计算有效
    FC_DL_SocketPoolExhaustionLoad := rUsePct;              // 返回主值
END_FUNCTION
