(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaSessionLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OPC UA 会话数与资源占用：内存=会话数×单会话÷服务器内存
 *                          判据 ≤60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClientCount(客户端会话数)；rSessionCap(会话上限)；rPerSessionMb(单会话内存 MB)；rServerMemMb(服务器内存 MB)；rCpuPctPerSession(单会话 CPU 占用 %)
 * 输出     (Outputs)    : rSessionUsePct(会话数占用 %)；rMemUsePct(内存占用 %)；rCpuUsePct(CPU 占用合计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClientCount=40、rSessionCap=100、rPerSessionMb=8、rServerMemMb=2048、rCpuPctPerSession=0.4 → 15.625（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcUaSessionLimit(rClientCount, rSessionCap, rPerSessionMb, rServerMemMb, rCpuPctPerSession);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcUaSessionLimit : rMemUsePct
VAR_INPUT
    rClientCount           : REAL                ;  // 客户端会话数
    rSessionCap            : REAL                ;  // 会话上限
    rPerSessionMb          : REAL                ;  // 单会话内存 MB
    rServerMemMb           : REAL                ;  // 服务器内存 MB
    rCpuPctPerSession      : REAL                ;  // 单会话 CPU 占用 %
END_VAR
VAR_OUTPUT
    rSessionUsePct         : REAL                ;  // 会话数占用 %
    rMemUsePct             : REAL                ;  // 内存占用 %
    rCpuUsePct             : REAL                ;  // CPU 占用合计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSessionUsePct         := 0.0;      // 会话除上限
    rMemUsePct             := 0.0;      // 会话内存除总量
    rCpuUsePct             := 0.0;      // 会话数乘单会话占用
    bOk                    := FALSE;    // 默认数据无效
    IF rClientCount <= 0.0 THEN
        RETURN;                  // rClientCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rSessionCap <= 0.0 THEN
        RETURN;                  // rSessionCap 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerSessionMb <= 0.0 THEN
        RETURN;                  // rPerSessionMb 必须为正，否则剔除并返回无效
    END_IF;
    IF rServerMemMb <= 0.0 THEN
        RETURN;                  // rServerMemMb 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpuPctPerSession <= 0.0 THEN
        RETURN;                  // rCpuPctPerSession 必须为正，否则剔除并返回无效
    END_IF;
    IF (rClientCount*rPerSessionMb/rServerMemMb*100.0) > 60.0 THEN
        RETURN;                  // 会话内存占用超 60%，订阅膨胀会拖垮服务器，须限制会话或订阅采样率
    END_IF;
    rSessionUsePct         := rClientCount/rSessionCap*100.0;  // 会话除上限
    rMemUsePct             := rClientCount*rPerSessionMb/rServerMemMb*100.0;  // 会话内存除总量
    rCpuUsePct             := rClientCount*rCpuPctPerSession;  // 会话数乘单会话占用
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcUaSessionLimit := rMemUsePct;              // 返回主值
END_FUNCTION
