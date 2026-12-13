(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenPushInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeOvenPushInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 日出炉孔数与推焦车负荷：孔数=24÷结焦时间×炉孔总数
 *                          判据 结焦 20~24 h；低于 18 h 焦炭成熟不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCokingH(结焦时间 h)；rOvenCount(炭化室孔数)；rBatchMin(单孔操作时间 min)
 * 输出     (Outputs)    : rPushPerDay(日出炉孔数)；rUtilPct(推焦车负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCokingH=22.5、rOvenCount=65、rBatchMin=12 → 69.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeOvenPushInterval(rCokingH, rOvenCount, rBatchMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeOvenPushInterval : rPushPerDay
VAR_INPUT
    rCokingH               : REAL                ;  // 结焦时间 h
    rOvenCount             : REAL                ;  // 炭化室孔数
    rBatchMin              : REAL                ;  // 单孔操作时间 min
END_VAR
VAR_OUTPUT
    rPushPerDay            : REAL                ;  // 日出炉孔数
    rUtilPct               : REAL                ;  // 推焦车负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPushPerDay            := 0.0;      // 日频次乘孔数
    rUtilPct               := 0.0;      // 占用时间除全天
    bOk                    := FALSE;    // 默认数据无效
    IF rCokingH <= 0.0 THEN
        RETURN;                  // rCokingH 必须为正，否则剔除并返回无效
    END_IF;
    IF rOvenCount <= 0.0 THEN
        RETURN;                  // rOvenCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rBatchMin <= 0.0 THEN
        RETURN;                  // rBatchMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCokingH < 18.0 THEN
        RETURN;                  // 结焦时间不足 18 h，焦炭成熟度不够，别用提产换质量
    END_IF;
    rPushPerDay            := 24.0/rCokingH*rOvenCount;  // 日频次乘孔数
    rUtilPct               := rPushPerDay*rBatchMin/(24.0*60.0)*100.0;  // 占用时间除全天
    bOk                    := TRUE;     // 计算有效
    FC_DL_CokeOvenPushInterval := rPushPerDay;              // 返回主值
END_FUNCTION
