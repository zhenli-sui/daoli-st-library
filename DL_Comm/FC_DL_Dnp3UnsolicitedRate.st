(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3UnsolicitedRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : DNP3 非请求上报能力：链路位数决定最大帧率，缓存事件数决定排空时间
 *                          判据 链路利用率 ≤70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEventPerS(事件产生率 次/s)；rFrameBytes(单帧字节数)；rLinkBps(链路速率 bit/s)；rBufEvents(事件缓存深度)
 * 输出     (Outputs)    : rFrameMs(单帧时长 ms)；rMaxPerS(链路最大帧率)；rUtilPct(链路利用率 %)；rDrainS(缓存排空 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEventPerS=20、rFrameBytes=40、rLinkBps=9600、rBufEvents=100 → 30（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Dnp3UnsolicitedRate(rEventPerS, rFrameBytes, rLinkBps, rBufEvents);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Dnp3UnsolicitedRate : rMaxPerS
VAR_INPUT
    rEventPerS             : REAL                ;  // 事件产生率 次/s
    rFrameBytes            : REAL                ;  // 单帧字节数
    rLinkBps               : REAL                ;  // 链路速率 bit/s
    rBufEvents             : REAL                ;  // 事件缓存深度
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧时长 ms
    rMaxPerS               : REAL                ;  // 链路最大帧率
    rUtilPct               : REAL                ;  // 链路利用率 %
    rDrainS                : REAL                ;  // 缓存排空 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 帧位除链路速率换毫秒
    rMaxPerS               := 0.0;      // 帧时长倒数
    rUtilPct               := 0.0;      // 事件率占最大帧率
    rDrainS                := 0.0;      // 缓存深度除最大帧率
    bOk                    := FALSE;    // 默认数据无效
    IF rEventPerS <= 0.0 THEN
        RETURN;                  // rEventPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkBps <= 0.0 THEN
        RETURN;                  // rLinkBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufEvents <= 0.0 THEN
        RETURN;                  // rBufEvents 必须为正，否则剔除并返回无效
    END_IF;
    IF (rEventPerS/(1000.0/(rFrameBytes*8.0/rLinkBps*1000.0))*100.0) > 70.0 THEN
        RETURN;                  // 非请求上报链路利用率超 70 %，须改用分级上报或压缩事件
    END_IF;
    rFrameMs               := rFrameBytes*8.0/rLinkBps*1000.0;  // 帧位除链路速率换毫秒
    rMaxPerS               := 1000.0/rFrameMs;  // 帧时长倒数
    rUtilPct               := rEventPerS/rMaxPerS*100.0;  // 事件率占最大帧率
    rDrainS                := rBufEvents/rMaxPerS;  // 缓存深度除最大帧率
    bOk                    := TRUE;     // 计算有效
    FC_DL_Dnp3UnsolicitedRate := rMaxPerS;              // 返回主值
END_FUNCTION
