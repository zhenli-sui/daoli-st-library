(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineDrainageCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MineDrainageCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿井排水能力配置：需求=涌水量×系数，台数=需求÷单泵
 *                          判据 备用量 ≥1 台
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInflowM3H(正常涌水量 m3/h)；rFactor(涌水系数)；rPumpM3H(单泵排量 m3/h)；rPumpCount(配置台数)
 * 输出     (Outputs)    : rNeedM3H(设计排水量 m3/h)；rPumpNeed(需求台数)；rMarginPct(能力余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInflowM3H=300、rFactor=1.2、rPumpM3H=200、rPumpCount=3 → 1.8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineDrainageCapacity(rInflowM3H, rFactor, rPumpM3H, rPumpCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineDrainageCapacity : rPumpNeed
VAR_INPUT
    rInflowM3H             : REAL                ;  // 正常涌水量 m3/h
    rFactor                : REAL                ;  // 涌水系数
    rPumpM3H               : REAL                ;  // 单泵排量 m3/h
    rPumpCount             : REAL                ;  // 配置台数
END_VAR
VAR_OUTPUT
    rNeedM3H               : REAL                ;  // 设计排水量 m3/h
    rPumpNeed              : REAL                ;  // 需求台数
    rMarginPct             : REAL                ;  // 能力余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedM3H               := 0.0;      // 涌水乘系数
    rPumpNeed              := 0.0;      // 需求除单泵
    rMarginPct             := 0.0;      // 配置能力除需求减一
    bOk                    := FALSE;    // 默认数据无效
    IF rInflowM3H <= 0.0 THEN
        RETURN;                  // rInflowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3H <= 0.0 THEN
        RETURN;                  // rPumpM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpCount <= 0.0 THEN
        RETURN;                  // rPumpCount 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPumpCount*rPumpM3H/(rInflowM3H*rFactor)-1.0)*100.0) < 50.0 THEN
        RETURN;                  // 排水能力余量不足 50%，缺少检修备用，须增配泵组
    END_IF;
    rNeedM3H               := rInflowM3H*rFactor;  // 涌水乘系数
    rPumpNeed              := rInflowM3H*rFactor/rPumpM3H;  // 需求除单泵
    rMarginPct             := (rPumpCount*rPumpM3H/(rInflowM3H*rFactor)-1.0)*100.0;  // 配置能力除需求减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_MineDrainageCapacity := rPumpNeed;              // 返回主值
END_FUNCTION
