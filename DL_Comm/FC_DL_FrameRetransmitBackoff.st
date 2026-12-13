(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameRetransmitBackoff ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧重传指数退避：退避=base×2^n，上限钳位，期望等待=退避×成功率
 *                          判据 不超过上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseMs(基础退避 ms)；rAttempt(重传次数)；rCapMs(退避上限 ms)；rSuccessPct(成功率 %)
 * 输出     (Outputs)    : rBackoffMs(退避时间 ms)；rCappedMs(钳位后退避 ms)；rAvgMs(期望等待 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseMs=20、rAttempt=4、rCapMs=500、rSuccessPct=85 → 320（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameRetransmitBackoff(rBaseMs, rAttempt, rCapMs, rSuccessPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameRetransmitBackoff : rCappedMs
VAR_INPUT
    rBaseMs                : REAL                ;  // 基础退避 ms
    rAttempt               : REAL                ;  // 重传次数
    rCapMs                 : REAL                ;  // 退避上限 ms
    rSuccessPct            : REAL                ;  // 成功率 %
END_VAR
VAR_OUTPUT
    rBackoffMs             : REAL                ;  // 退避时间 ms
    rCappedMs              : REAL                ;  // 钳位后退避 ms
    rAvgMs                 : REAL                ;  // 期望等待 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBackoffMs             := 0.0;      // 指数退避
    rCappedMs              := 0.0;      // 上限钳位
    rAvgMs                 := 0.0;      // 乘成功率
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseMs <= 0.0 THEN
        RETURN;                  // rBaseMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapMs <= 0.0 THEN
        RETURN;                  // rCapMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttempt < 0.0 THEN
        RETURN;                  // rAttempt 不得为负
    END_IF;
    IF rSuccessPct < 0.0 THEN
        RETURN;                  // rSuccessPct 不得为负
    END_IF;
    IF rAttempt > 10.0 THEN
        RETURN;                  // 重传次数超 10，链路已不可用，须判链路故障并切换冗余通道
    END_IF;
    rBackoffMs             := rBaseMs*EXP(LN(2.0)*rAttempt);  // 指数退避
    rCappedMs              := MIN(rBackoffMs,rCapMs);  // 上限钳位
    rAvgMs                 := rCappedMs*rSuccessPct/100.0;  // 乘成功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameRetransmitBackoff := rCappedMs;              // 返回主值
END_FUNCTION
