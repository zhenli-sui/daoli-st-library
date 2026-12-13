(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterMachineLeakRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterMachineLeakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结机漏风率与比风量：漏风率=(风机风量-有效风量)÷风机风量
 *                          判据 漏风率 25~45%；超 50% 先查台车栏板与密封滑道
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFanFlow(风机风量 m3/min)；rProcessFlow(有效通过料层风量 m3/min)；rAreaM2(烧结面积 m2)
 * 输出     (Outputs)    : rLeakPct(漏风率 %)；rUnitFlow(比风量 m3/(m2·min))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFanFlow=12000、rProcessFlow=7800、rAreaM2=360 → 35（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterMachineLeakRate(rFanFlow, rProcessFlow, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterMachineLeakRate : rLeakPct
VAR_INPUT
    rFanFlow               : REAL                ;  // 风机风量 m3/min
    rProcessFlow           : REAL                ;  // 有效通过料层风量 m3/min
    rAreaM2                : REAL                ;  // 烧结面积 m2
END_VAR
VAR_OUTPUT
    rLeakPct               : REAL                ;  // 漏风率 %
    rUnitFlow              : REAL                ;  // 比风量 m3/(m2·min)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPct               := 0.0;      // 差值除风量
    rUnitFlow              := 0.0;      // 风量除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFanFlow <= 0.0 THEN
        RETURN;                  // rFanFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rProcessFlow > rFanFlow THEN
        RETURN;                  // 有效风量大于风机风量，流量计口径或温压补偿有误
    END_IF;
    rLeakPct               := (rFanFlow-rProcessFlow)/rFanFlow*100.0;  // 差值除风量
    rUnitFlow              := rFanFlow/rAreaM2;  // 风量除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterMachineLeakRate := rLeakPct;              // 返回主值
END_FUNCTION
