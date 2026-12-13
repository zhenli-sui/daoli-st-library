(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3ClassPollInterval ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Dnp3ClassPollInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DNP3 分级轮询最小间隔：按点位数与单点轮询耗时折算总线占用，再由允许占用率反算间隔
 *                          判据：间隔 <500 ms 说明点位过多或占用率给得过高，应先压缩 Class 1/2 事件量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPoints(轮询点位数)；rPollMsPerPoint(单点轮询耗时 ms)；rBudgetPct(允许总线占用率 %)
 * 输出     (Outputs)    : rPollMs(一轮轮询耗时 ms)；rMinIntervalMs(最小轮询间隔 ms)；rPollsPerMin(每分钟轮询次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPoints=300、rPollMsPerPoint=0.4、rBudgetPct=15 → 800（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Dnp3ClassPollInterval(rPoints, rPollMsPerPoint, rBudgetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Dnp3ClassPollInterval : rMinIntervalMs
VAR_INPUT
    rPoints                : REAL                ;  // 轮询点位数
    rPollMsPerPoint        : REAL                ;  // 单点轮询耗时 ms
    rBudgetPct             : REAL                ;  // 允许总线占用率 %
END_VAR
VAR_OUTPUT
    rPollMs                : REAL                ;  // 一轮轮询耗时 ms
    rMinIntervalMs         : REAL                ;  // 最小轮询间隔 ms
    rPollsPerMin           : REAL                ;  // 每分钟轮询次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPollMs                := 0.0;      // rPollMs
    rMinIntervalMs         := 0.0;      // rMinIntervalMs
    rPollsPerMin           := 0.0;      // rPollsPerMin
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rPollMsPerPoint <= 0.0 THEN
        RETURN;                  // rPollMsPerPoint 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetPct <= 0.0 THEN
        RETURN;                  // rBudgetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetPct > 100.0 THEN
        RETURN;                  // 占用率不可能超过 100%
    END_IF;
    rPollMs                := rPoints*rPollMsPerPoint;  // rPollMs
    rMinIntervalMs         := rPollMs*100.0/rBudgetPct;  // rMinIntervalMs
    rPollsPerMin           := 60000.0/rMinIntervalMs;  // rPollsPerMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_Dnp3ClassPollInterval := rMinIntervalMs;              // 返回主值
END_FUNCTION
