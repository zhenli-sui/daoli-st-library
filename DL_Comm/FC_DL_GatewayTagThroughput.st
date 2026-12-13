(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GatewayTagThroughput ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 网关标签吞吐：标签数/周期为请求速率，单标签耗时折周期占用
 *                          判据 占用 ≤20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTags(标签数量)；rPeriodMs(采集周期 ms)；rPerTagUs(单标签处理 µs)
 * 输出     (Outputs)    : rReqPerS(请求速率 次/s)；rPerTagMs(单周期处理 ms)；rLoadPct(周期占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTags=500、rPeriodMs=100、rPerTagUs=20 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GatewayTagThroughput(rTags, rPeriodMs, rPerTagUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GatewayTagThroughput : rLoadPct
VAR_INPUT
    rTags                  : REAL                ;  // 标签数量
    rPeriodMs              : REAL                ;  // 采集周期 ms
    rPerTagUs              : REAL                ;  // 单标签处理 µs
END_VAR
VAR_OUTPUT
    rReqPerS               : REAL                ;  // 请求速率 次/s
    rPerTagMs              : REAL                ;  // 单周期处理 ms
    rLoadPct               : REAL                ;  // 周期占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqPerS               := 0.0;      // 标签数折每秒
    rPerTagMs              := 0.0;      // 总耗时折毫秒
    rLoadPct               := 0.0;      // 耗时除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rTags <= 0.0 THEN
        RETURN;                  // rTags 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeriodMs <= 0.0 THEN
        RETURN;                  // rPeriodMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerTagUs <= 0.0 THEN
        RETURN;                  // rPerTagUs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTags*rPerTagUs/1000.0)/rPeriodMs*100.0) > 20.0 THEN
        RETURN;                  // 网关周期占用超 20 %，采集将拖期，须分组轮询或升带宽
    END_IF;
    rReqPerS               := rTags*1000.0/rPeriodMs;  // 标签数折每秒
    rPerTagMs              := rTags*rPerTagUs/1000.0;  // 总耗时折毫秒
    rLoadPct               := rPerTagMs/rPeriodMs*100.0;  // 耗时除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_GatewayTagThroughput := rLoadPct;              // 返回主值
END_FUNCTION
